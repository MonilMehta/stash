import CoreImage
import SwiftUI

/// Work in display points, even when a 500 px thumbnail is used in both a row and a detail view.
nonisolated struct StickerSpec: Hashable, Sendable {
    static let rim: CGFloat = 4
    // The extra area is drawn outside layout, just like a SwiftUI shadow.
    static let bleed: CGFloat = 16
    let length: Int
    let scale: CGFloat
    let paper: Color.Resolved
    let edge: Color.Resolved
    let shadow: Color.Resolved
}

/// One context and a serial render queue. A second request for the same bitmap can
/// only reach the cache after the first one has finished writing it.
actor StickerRenderer {
    static let shared = StickerRenderer()
    private let cache = NSCache<NSString, Entry>()
    private lazy var context = CIContext(options: [.cacheIntermediates: false])

    private init() {
        cache.totalCostLimit = 40 * 1024 * 1024
        cache.countLimit = 100
    }

    private final class Entry {
        weak var source: UIImage?
        let spec: StickerSpec
        let image: UIImage

        init(source: UIImage, spec: StickerSpec, image: UIImage) {
            self.source = source
            self.spec = spec
            self.image = image
        }
    }

    func sticker(for image: UIImage, spec: StickerSpec) -> UIImage? {
        guard spec.length > 0, image.size.width > 0, image.size.height > 0,
              !Task.isCancelled else { return nil }
        let key = "\(ObjectIdentifier(image))-\(spec.hashValue)" as NSString
        // Checking the weak source protects against pointer reuse without pinning full-size photos.
        if let hit = cache.object(forKey: key), hit.source === image, hit.spec == spec {
            return hit.image
        }

        guard let bitmap = autoreleasepool(invoking: { render(image, spec: spec) }) else { return nil }
        let result = UIImage(cgImage: bitmap)
        cache.setObject(Entry(source: image, spec: spec, image: result), forKey: key,
                        cost: bitmap.bytesPerRow * bitmap.height)
        return result
    }

    private func render(_ image: UIImage, spec: StickerSpec) -> CGImage? {
        let length = CGFloat(spec.length)
        let density = min(spec.scale, 1536 / length)
        let pixels = length * density
        let source: CIImage
        if image.imageOrientation == .up, let cg = image.cgImage {
            let factor = pixels / CGFloat(max(cg.width, cg.height))
            source = CIImage(cgImage: cg).transformed(by: .init(scaleX: factor, y: factor),
                                                       highQualityDownsample: true)
        } else {
            // UIKit also handles mirrored image orientations and vector-backed UIImages.
            let factor = pixels / max(image.size.width, image.size.height)
            let size = image.size.applying(.init(scaleX: factor, y: factor))
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let upright = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
            guard let cg = upright.cgImage else { return nil }
            source = CIImage(cgImage: cg)
        }

        let bleed = StickerSpec.bleed * density
        let bounds = source.extent.insetBy(dx: -bleed, dy: -bleed).integral
        // Expand onto clear pixels before dilation, including when the cutout touches a crop edge.
        let padded = source.composited(over: CIImage(color: .clear).cropped(to: bounds))
        let mask = padded.applyingFilter("CIMorphologyMaximum", parameters: [
            kCIInputRadiusKey: StickerSpec.rim * density
        ]).applyingGaussianBlur(sigma: 0.45).cropped(to: bounds)

        func stock(_ color: Color.Resolved) -> CIImage {
            CIImage(color: CIColor(cgColor: color.cgColor))
                .applyingFilter("CISourceInCompositing", parameters: [kCIInputBackgroundImageKey: mask])
        }

        // Core Image is y-up. The small exposed lower lip and the diffuse shadow
        // are baked into the same texture as the paper, so grids draw just one image.
        let lip = stock(spec.edge).transformed(by: .init(translationX: 0, y: -0.85 * density))
        let shadow = stock(spec.shadow)
            .transformed(by: .init(translationX: 0, y: -3 * density))
            .applyingGaussianBlur(sigma: 2.5 * density)
        let result = source.composited(over: stock(spec.paper))
            .composited(over: lip)
            .composited(over: shadow)
        return context.createCGImage(result, from: bounds, format: .RGBA8,
                                     colorSpace: CGColorSpace(name: CGColorSpace.sRGB), deferred: false)
    }
}
