#if DEBUG
import CoreGraphics
import Foundation
import ImageIO
import SwiftData

/// Demo content for the simulator, which has no camera. Launch with `-seed` to fill an empty library.
/// Images are plain bundle resources named `sample-<name>.jpg`; missing ones are skipped.
enum SampleLibrary {
    nonisolated struct Sample {
        let file, title, details: String
        let kind: ItemKind
        let tags, aliases: [String]
        let place, spot: String
        var text = "", merchant: String?, amount: String?, expiresInDays: Int?
    }

    nonisolated static let samples: [Sample] = [
        Sample(file: "sample-keys", title: "Car keys", details: "Black key fob on a leather loop with two silver keys.",
               kind: .object, tags: ["keys", "car"], aliases: ["fob", "ignition key"], place: "Hallway", spot: "Top drawer"),
        Sample(file: "sample-passport", title: "Passport", details: "Navy passport.", kind: .document,
               tags: ["travel", "ID"], aliases: ["travel document"], place: "Bedroom safe", spot: "Blue folder",
               text: "PASSPORT", expiresInDays: 74),
        Sample(file: "sample-receipt", title: "Headphones receipt", details: "Receipt for wireless headphones, one year warranty.",
               kind: .warranty, tags: ["warranty", "electronics"], aliases: ["bill", "invoice"], place: "Desk", spot: "Second drawer",
               text: "NORTHSIDE AUDIO WIRELESS HEADPHONES TOTAL 249.00 1 YEAR WARRANTY", merchant: "Northside Audio", amount: "$249.00", expiresInDays: 21),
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
        guard let url = Bundle.main.url(forResource: file, withExtension: ext),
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
            let analysis = CaptureAnalysis(title: sample.title, details: sample.details, kind: sample.kind, tags: sample.tags,
                                           aliases: sample.aliases, recognizedText: sample.text, suggestedPlace: nil, suggestedSpot: nil,
                                           document: DocumentFacts(merchant: sample.merchant, amount: sample.amount, purchaseDate: nil, expiryDate: expiry))
            _ = try? services.store.add(photo: photo, sticker: sticker, analysis: analysis, placeName: sample.place, spot: sample.spot)
        }
    }
}

#if targetEnvironment(simulator)
/// Runs the real analyzer, adding the prepared cutout when the photo is one of the samples.
nonisolated struct SimulatorAnalyzer: PhotoAnalyzing {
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
                    let match = Self.frames.first { Self.isSame(SampleLibrary.image($0.key), image) }
                    var lifted = false
                    for try await event in OnDeviceAnalyzer().analyze(image, knownPlaces: knownPlaces) {
                        if case .sticker = event { lifted = true }
                        output.yield(event)
                        if case .textRegions = event, !lifted, let match, let sticker = SampleLibrary.sticker(match.key) {
                            try await Task.sleep(for: .milliseconds(700))
                            output.yield(.sticker(sticker, frame: match.value))
                            lifted = true
                        }
                    }
                    output.finish()
                } catch { output.finish(throwing: error) }
            }
            output.onTermination = { _ in worker.cancel() }
        }
    }

    private static func isSame(_ a: CGImage?, _ b: CGImage) -> Bool {
        guard let a, let x = grid(a), let y = grid(b) else { return false }
        return zip(x, y).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) } < x.count * 6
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
