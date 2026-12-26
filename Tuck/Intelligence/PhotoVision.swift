import CoreGraphics
import CoreImage
import CoreVideo
import Foundation
import Vision

nonisolated struct PhotoVision: Sendable {
    let text: String
    let labels: [String]
    let barcodes: [String]
    let isDocument: Bool
    let evidence: DocumentEvidence

    @concurrent
    static func scan(_ image: CGImage, emit: @escaping @Sendable (AnalysisEvent) -> Void) async throws -> PhotoVision {
        try Task.checkCancellation()
        // Keep requests independent. For example, an unsupported mask request mustn't lose OCR.
        async let ocr = recognizeText(image)
        async let foreground = foregroundMask(image)
        async let classifications = try? ClassifyImageRequest().perform(on: image)
        async let document = try? DetectDocumentSegmentationRequest().perform(on: image)
        async let codes = readBarcodes(image)

        let lines = await ocr
        try Task.checkCancellation()
        let regions = lines.map {
            $0.boundingBox.verticallyFlipped().cgRect.intersection(NormalizedRect.fullImage.cgRect)
        }.filter { !$0.isEmpty }
        emit(.textRegions(regions))

        let text = lines.map(\.transcript).joined(separator: "\n")
        let evidence = DocumentEvidence(text: text)
        let labels = (await classifications ?? []).filter { $0.confidence >= 0.15 }
            .sorted { $0.confidence > $1.confidence }.prefix(8).map(\.identifier)
        let page = await document
        let pageArea = page.map { $0.boundingBox.width * $0.boundingBox.height } ?? 0
        let paper = evidence.kind != nil
            || labels.contains { ["receipt", "document", "passport", "invoice"].contains($0.lowercased()) }
            || (pageArea >= 0.2 && (page?.confidence ?? 0) >= 0.6 && (lines.count >= 2 || pageArea > 0.65))
            || (lines.count >= 10 && regions.reduce(0) { $0 + $1.width * $1.height } > 0.08)

        try Task.checkCancellation()
        if !paper, let (mask, handler) = await foreground,
           let cutout = sticker(mask, handler: handler), !Task.isCancelled {
            emit(cutout)
        }
        let barcodes = await codes
        try Task.checkCancellation()
        return PhotoVision(text: text, labels: labels, barcodes: barcodes, isDocument: paper, evidence: evidence)
    }

    private static func recognizeText(_ image: CGImage) async -> [RecognizedTextObservation] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        return (try? await request.perform(on: image)) ?? []
    }

    private static func readBarcodes(_ image: CGImage) async -> [String] {
        var request = DetectBarcodesRequest()
        request.symbologies = [.ean8, .ean13, .upce, .code39, .code128, .itf14]
        return (try? await request.perform(on: image))?.compactMap(\.payloadString) ?? []
    }

    private static func foregroundMask(_ image: CGImage) async -> (InstanceMaskObservation, ImageRequestHandler)? {
        // Bound the later RGBA allocation while retaining full resolution for OCR.
        let source = CIImage(cgImage: image)
        let scale = min(1, 1600 / max(source.extent.width, source.extent.height))
        let resized = source.transformed(by: CGAffineTransform(scaleX: scale, y: scale), highQualityDownsample: true)
        let handler = ImageRequestHandler(resized)
        guard let mask = try? await handler.perform(GenerateForegroundInstanceMaskRequest()) else { return nil }
        return (mask, handler)
    }

    private static let context = CIContext(options: [.cacheIntermediates: false])

    private static func sticker(_ mask: InstanceMaskObservation, handler: ImageRequestHandler) -> AnalysisEvent? {
        var best: (id: Int, subject: Subject)?
        for id in mask.allInstances {
            guard !Task.isCancelled else { return nil }
            guard let buffer = try? mask.generateMask(for: IndexSet(integer: id)),
                  let subject = Subject(buffer), subject.score > (best?.subject.score ?? 0) else { continue }
            best = (id, subject)
        }
        guard let best, best.subject.coverage < 0.9, !Task.isCancelled,
              let buffer = try? mask.generateMaskedImage(for: IndexSet(integer: best.id), imageFrom: handler)
        else { return nil }

        // Both the mask rows and the overlay run top down. Flip only for Core Image's crop.
        let image = CIImage(cvPixelBuffer: buffer)
        let size = image.extent.size
        let subject = best.subject.bounds.applying(CGAffineTransform(scaleX: size.width, y: size.height))
        let margin = max(2, 0.04 * max(subject.width, subject.height))
        let crop = subject.insetBy(dx: -margin, dy: -margin).integral.intersection(image.extent)
        let ciCrop = CGRect(x: crop.minX, y: size.height - crop.maxY, width: crop.width, height: crop.height)
        guard !crop.isEmpty, !Task.isCancelled,
              let result = context.createCGImage(image, from: ciCrop) else { return nil }
        let frame = crop.applying(CGAffineTransform(scaleX: 1 / size.width, y: 1 / size.height))
        return .sticker(result, frame: frame)
    }

    /// Measure the low-resolution per-instance float masks before rendering a single cutout.
    private nonisolated struct Subject {
        let bounds: CGRect
        let coverage: Double
        let score: Double

        init?(_ buffer: CVPixelBuffer) {
            guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_OneComponent32Float,
                  CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else { return nil }
            defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
            guard let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
            let width = CVPixelBufferGetWidth(buffer), height = CVPixelBufferGetHeight(buffer)
            let stride = CVPixelBufferGetBytesPerRow(buffer)
            var left = width, right = 0, top = height, bottom = 0
            var count = 0, sumX = 0, sumY = 0
            for y in 0..<height {
                guard !Task.isCancelled else { return nil }
                let row = base.advanced(by: y * stride).assumingMemoryBound(to: Float.self)
                for x in 0..<width where row[x] >= 0.5 {
                    left = min(left, x)
                    right = max(right, x)
                    top = min(top, y)
                    bottom = y
                    count += 1
                    sumX += x
                    sumY += y
                }
            }
            guard count > 0 else { return nil }
            let pixels = CGRect(x: left, y: top, width: right - left + 1, height: bottom - top + 1)
            bounds = pixels.applying(CGAffineTransform(scaleX: 1 / CGFloat(width), y: 1 / CGFloat(height)))
            coverage = Double(count) / Double(width * height)
            let dx = (Double(sumX) / Double(count) + 0.5) / Double(width) - 0.5
            let dy = (Double(sumY) / Double(count) + 0.5) / Double(height) - 0.5
            score = coverage * (1 - 1.5 * (dx * dx + dy * dy))
        }
    }
}
