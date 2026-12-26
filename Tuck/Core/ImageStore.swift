import ImageIO
import UIKit
import UniformTypeIdentifiers

/// Photos and stickers live as files; SwiftData only holds their names.
nonisolated final class ImageStore: Sendable {
    static let shared = ImageStore()

    private let directory: URL
    private let cache = ThumbnailCache()

    init(directory: URL = .applicationSupportDirectory.appending(path: "Images", directoryHint: .isDirectory)) {
        self.directory = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func url(for file: String) -> URL { directory.appending(path: file) }

    func savePhoto(_ image: CGImage) throws -> String {
        try write(image, as: .heic, ext: "heic", quality: 0.85)
    }

    /// PNG keeps the transparent background.
    func saveSticker(_ image: CGImage) throws -> String {
        try write(image, as: .png, ext: "png", quality: 1)
    }

    typealias CaptureFiles = (photo: String, sticker: String?)

    func save(photo: CGImage, sticker: CGImage?) throws -> CaptureFiles {
        let file = try savePhoto(photo)
        do {
            return (file, try sticker.map(saveSticker))
        } catch {
            delete([file])
            throw error
        }
    }

    @concurrent
    func saveCapture(photo: CGImage, sticker: CGImage?) async throws -> CaptureFiles {
        try Task.checkCancellation()
        return try save(photo: photo, sticker: sticker)
    }

    func delete(_ files: [String?]) {
        for file in files.compactMap(\.self) where !file.isEmpty {
            try? FileManager.default.removeItem(at: url(for: file))
        }
    }

    /// Downsampled, decoded off the main thread, cached.
    @concurrent
    func thumbnail(_ file: String, maxPixel: CGFloat) async -> UIImage? {
        let key = "\(file)@\(Int(maxPixel))"
        if let hit = cache[key] { return hit }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        guard let source = CGImageSourceCreateWithURL(url(for: file) as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let result = UIImage(cgImage: image)
        cache[key] = result
        return result
    }

    private func write(_ image: CGImage, as type: UTType, ext: String, quality: CGFloat) throws -> String {
        let name = "\(UUID().uuidString).\(ext)"
        guard let destination = CGImageDestinationCreateWithURL(url(for: name) as CFURL, type.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            delete([name])
            throw CocoaError(.fileWriteUnknown)
        }
        return name
    }
}

/// NSCache is documented as thread-safe, which the compiler cannot see.
private nonisolated final class ThumbnailCache: @unchecked Sendable {
    private let storage = NSCache<NSString, UIImage>()
    init() { storage.countLimit = 300 }
    subscript(key: String) -> UIImage? {
        get { storage.object(forKey: key as NSString) }
        set {
            if let newValue { storage.setObject(newValue, forKey: key as NSString) }
            else { storage.removeObject(forKey: key as NSString) }
        }
    }
}
