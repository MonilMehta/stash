#if DEBUG
import CoreGraphics
import Foundation
import ImageIO
import SwiftData

/// Demo content for the simulator, which has no camera. Launch with `-seed` to fill an empty library.
/// The welcome shares a few images with the demo library, even in Release.
enum SampleLibrary {
    nonisolated struct Sample {
        let file, title, details: String
        let kind: ItemKind
        let tags, aliases: [String]
        let place, spot: String
        var text = "", merchant: String?, amount: String?, expiresInDays: Int?

        func analysis(document: DocumentFacts?, recognizedText: String = "") -> CaptureAnalysis {
            CaptureAnalysis(title: title, details: details, kind: kind, tags: tags, aliases: aliases,
                            recognizedText: recognizedText.isEmpty ? text : recognizedText,
                            suggestedPlace: nil, suggestedSpot: nil, document: document)
        }
    }

    nonisolated static let samples: [Sample] = [
        Sample(file: "sample-keys", title: "Car keys", details: "Black key fob on a leather loop with two silver keys.",
               kind: .object, tags: ["keys", "car"], aliases: ["fob", "ignition key"], place: "Hallway", spot: "Top drawer"),
        Sample(file: "sample-passport", title: "Passport", details: "Navy passport.", kind: .document,
               tags: ["travel", "ID"], aliases: ["travel document"], place: "Bedroom safe", spot: "Blue folder",
               text: "PASSPORT", expiresInDays: 74),
        Sample(file: "sample-receipt", title: "Headphones receipt", details: "Receipt for wireless headphones, one year warranty.",
               kind: .warranty, tags: ["warranty", "electronics"], aliases: ["bill", "invoice"], place: "Desk", spot: "Second drawer",
               text: "NORTHSIDE AUDIO\n12 Dec 2026\nWireless Headphones\nTOTAL $249.00\n1 YEAR WARRANTY",
               merchant: "Northside Audio", amount: "$249.00", expiresInDays: 21),
        Sample(file: "sample-headphones", title: "Headphones", details: "Over-ear wireless headphones.", kind: .object,
               tags: ["audio"], aliases: ["headset", "cans"], place: "Backpack", spot: "Front pocket"),
        Sample(file: "sample-charger", title: "Laptop charger", details: "White USB-C charger with a coiled cable.", kind: .object,
               tags: ["cable", "power"], aliases: ["adapter", "power brick"], place: "Desk", spot: "Cable box"),
        Sample(file: "sample-drill", title: "Cordless drill", details: "Compact drill with a battery pack.", kind: .object,
               tags: ["tools"], aliases: ["screwdriver", "power tool"], place: "Garage", spot: "Red toolbox"),
    ]

    nonisolated static func image(_ file: String) -> CGImage? {
        load(file, "jpg")
    }

    /// Cutouts made ahead of time on a Mac: the simulator cannot run subject lifting.
    nonisolated static func sticker(_ file: String) -> CGImage? {
        load("\(file)-sticker", "png")
    }

    private nonisolated static func load(_ file: String, _ ext: String) -> CGImage? {
        // Release excludes sample-* resources. Shared artwork uses the bare name.
        let name = file.trimmingPrefix("sample-")
        guard let url = Bundle.main.url(forResource: String(name), withExtension: ext)
                ?? Bundle.main.url(forResource: file, withExtension: ext),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    static func seedIfRequested(_ services: AppServices) async {
        guard ProcessInfo.processInfo.arguments.contains("-seed"),
              (try? services.container.mainContext.fetchCount(FetchDescriptor<Item>())) == 0 else { return }
        for sample in samples.reversed() {
            guard let photo = image(sample.file) else { continue }
            let sticker = sample.kind.isPaper ? nil : sticker(sample.file)
            let expiry = sample.expiresInDays.flatMap { Calendar.current.date(byAdding: .day, value: $0, to: .now) }
            let analysis = sample.analysis(document: DocumentFacts(merchant: sample.merchant, amount: sample.amount,
                                                                   purchaseDate: nil, expiryDate: expiry))
            _ = try? services.store.add(photo: photo, sticker: sticker, analysis: analysis, placeName: sample.place, spot: sample.spot)
        }
    }
}

#if targetEnvironment(simulator)
/// Run Vision on every photo. For bundled examples the simulator can also show
/// the prepared cutout and name without requiring Apple Intelligence.
nonisolated struct SimulatorAnalyzer: PhotoAnalyzing {
    var analyzer: any PhotoAnalyzing = OnDeviceAnalyzer()

    private static let frames: [String: CGRect] = [
        "sample-keys": CGRect(x: 0.0983, y: 0.1906, width: 0.8325, height: 0.6437),
        "sample-headphones": CGRect(x: 0.0458, y: 0.13, width: 0.9, height: 0.7619),
        "sample-charger": CGRect(x: 0, y: 0.0463, width: 0.9183, height: 0.9138),
        "sample-drill": CGRect(x: 0.12, y: 0.2275, width: 0.725, height: 0.6506),
    ]

    func analyze(_ image: CGImage, knownPlaces: [String]) -> AsyncThrowingStream<AnalysisEvent, any Error> {
        AsyncThrowingStream { output in
            let worker = Task.detached {
                do {
                    let sample = Self.sample(for: image)
                    var prepared = false
                    for try await event in analyzer.analyze(image, knownPlaces: knownPlaces) {
                        try Task.checkCancellation()
                        guard let sample else { output.yield(event); continue }
                        switch event {
                        case .textRegions:
                            output.yield(event)
                            if let frame = Self.frames[sample.file], let sticker = SampleLibrary.sticker(sample.file) {
                                output.yield(.sticker(sticker, frame: frame))
                                prepared = true
                            }
                        case .sticker:
                            if !prepared && !sample.kind.isPaper { output.yield(event) }
                        case .draft(let analysis):
                            output.yield(.draft(Self.review(analysis, sample: sample)))
                        case .finished(let analysis):
                            output.yield(.finished(Self.review(analysis, sample: sample)))
                        }
                    }
                    output.finish()
                } catch { output.finish(throwing: error) }
            }
            output.onTermination = { _ in worker.cancel() }
        }
    }

    private static func review(_ analysis: CaptureAnalysis, sample: SampleLibrary.Sample) -> CaptureAnalysis {
        var document: DocumentFacts?
        if sample.kind.isPaper {
            // The receipt shows a real purchase date. Relative demo expiries and
            // example locations are only for a library launched with -seed.
            var facts = DocumentEvidence(text: sample.text, locale: Locale(identifier: "en_US")).facts
            facts.merchant = sample.merchant
            document = facts
        }
        return sample.analysis(document: document, recognizedText: analysis.recognizedText)
    }

    private static func sample(for image: CGImage) -> SampleLibrary.Sample? {
        guard let pixels = grid(image) else { return nil }
        return SampleLibrary.samples.first { sample in
            guard let original = SampleLibrary.image(sample.file),
                  original.width == image.width, original.height == image.height else { return false }
            return grid(original) == pixels
        }
    }

    private static func grid(_ image: CGImage) -> [UInt8]? {
        guard let context = CGContext(data: nil, width: 12, height: 16, bitsPerComponent: 8, bytesPerRow: 12,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0) else { return nil }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: 12, height: 16))
        return context.data.map { Array(UnsafeRawBufferPointer(start: $0, count: 192)) }
    }
}
#endif
#endif
