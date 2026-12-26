import ImageIO
import PhotosUI
import SwiftUI
import VisionKit

nonisolated enum CaptureInput {
    private static let maxPixel: CGFloat = 2400

    static func image(picker: PhotosPickerItem) async throws -> CGImage {
        guard let data = try await picker.loadTransferable(type: Data.self) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return try await image(data: data)
    }

    // Decode and orient in one pass so a full-resolution camera image never needs
    // a second full-size bitmap just to rotate it.
    @concurrent
    static func image(data: Data) async throws -> CGImage {
        try Task.checkCancellation()
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let result = CGImageSourceCreateThumbnailAtIndex(
                source, CGImageSourceGetPrimaryImageIndex(source), options as CFDictionary
              ) else { throw CocoaError(.fileReadCorruptFile) }
        return result
    }

    static func image(sample: CGImage) async throws -> CGImage {
        try await image(scan: UIImage(cgImage: sample))
    }

    @concurrent
    static func image(scan: UIImage) async throws -> CGImage {
        try Task.checkCancellation()
        let size = scan.size
        guard size.width > 0, size.height > 0 else { throw CocoaError(.fileReadCorruptFile) }
        let scale = min(scan.scale, maxPixel / max(size.width, size.height))
        if scale == scan.scale, scan.imageOrientation == .up, let image = scan.cgImage {
            return image
        }

        // UIImage.size and draw(in:) both account for rotation and mirroring.
        let pixels = CGSize(width: max(1, (size.width * scale).rounded()),
                            height: max(1, (size.height * scale).rounded()))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let upright = UIGraphicsImageRenderer(size: pixels, format: format).image { _ in
            scan.draw(in: CGRect(origin: .zero, size: pixels))
        }
        guard let image = upright.cgImage else { throw CocoaError(.fileReadCorruptFile) }
        return image
    }
}

struct CaptureScanner: View {
    let onScan: (UIImage) -> Void
    let onCancel: () -> Void
    let onFailure: () -> Void
    @State private var pages: VNDocumentCameraScan?
    @State private var page = 0
    @State private var confirmingDiscard = false

    var body: some View {
        if let pages {
            pagePicker(pages)
        } else {
            CaptureDocumentCamera(onFinish: { scan in
                switch scan.pageCount {
                case 0: onFailure()
                case 1: onScan(scan.imageOfPage(at: 0))
                default: pages = scan
                }
            }, onCancel: onCancel, onFailure: onFailure)
            .ignoresSafeArea()
        }
    }

    // Item holds one photo. Let the user choose which page to keep, and only
    // request that page from VisionKit, even for a long scan.
    private func pagePicker(_ scan: VNDocumentCameraScan) -> some View {
        let image = scan.imageOfPage(at: page)
        return ScrollView {
            VStack(spacing: Theme.Space.m) {
                Text("Choose one page")
                    .font(.display(.title2))
                    .accessibilityAddTraits(.isHeader)
                Image(uiImage: image)
                    .resizable().scaledToFit()
                    .frame(maxHeight: 380)
                    .accessibilityLabel("Scanned page \(page + 1)")
                Stepper("Page \(page + 1) of \(scan.pageCount)", value: $page, in: 0...(scan.pageCount - 1))
                Button("Use this page") { onScan(image) }
                    .buttonStyle(PrimaryButtonStyle())
                Button(role: .destructive) {
                    confirmingDiscard = true
                } label: {
                    Text("Discard scan").frame(minHeight: 44).contentShape(.rect)
                }
                .foregroundStyle(Theme.coral)
                .confirmationDialog("Discard all scanned pages?", isPresented: $confirmingDiscard,
                                    titleVisibility: .visible) {
                    Button("Discard scan", role: .destructive, action: onCancel)
                    Button("Keep choosing", role: .cancel) {}
                }
            }
            .padding(Theme.Space.l)
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.canvas)
        .interactiveDismissDisabled()
    }
}

private struct CaptureDocumentCamera: UIViewControllerRepresentable {
    let onFinish: (VNDocumentCameraScan) -> Void
    let onCancel: () -> Void
    let onFailure: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, @MainActor VNDocumentCameraViewControllerDelegate {
        let camera: CaptureDocumentCamera

        init(_ camera: CaptureDocumentCamera) { self.camera = camera }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            camera.onFinish(scan)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            camera.onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFailWithError error: any Error) {
            camera.onFailure()
        }
    }
}
