#if DEBUG
import CoreGraphics
import Foundation
import ImageIO
import SwiftData

/// Demo content for the simulator, which has no camera. Launch with `-seed` to fill an empty library.
/// Images are plain bundle resources named `sample-<name>.jpg`; missing ones are skipped.
enum SampleLibrary {
    struct Sample {
        let file, title, details: String
        let kind: ItemKind
        let tags, aliases: [String]
        let place, spot: String
        var text = "", merchant: String?, amount: String?, expiresInDays: Int?
    }

    static let samples: [Sample] = [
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

    static func image(_ file: String) -> CGImage? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "jpg"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    static func seedIfRequested(_ services: AppServices) async {
        guard ProcessInfo.processInfo.arguments.contains("-seed"),
              (try? services.container.mainContext.fetchCount(FetchDescriptor<Item>())) == 0 else { return }
        for sample in samples.reversed() {
            guard let photo = image(sample.file) else { continue }
            var sticker: CGImage?
            if !sample.kind.isPaper, let events = Optional(services.analyzer.analyze(photo, knownPlaces: [])) {
                do {
                    for try await event in events {
                        if case .sticker(let cutout, _) = event { sticker = cutout; break }
                    }
                } catch {}
            }
            let expiry = sample.expiresInDays.flatMap { Calendar.current.date(byAdding: .day, value: $0, to: .now) }
            let analysis = CaptureAnalysis(title: sample.title, details: sample.details, kind: sample.kind, tags: sample.tags,
                                           aliases: sample.aliases, recognizedText: sample.text, suggestedPlace: nil, suggestedSpot: nil,
                                           document: DocumentFacts(merchant: sample.merchant, amount: sample.amount, purchaseDate: nil, expiryDate: expiry))
            _ = try? services.store.add(photo: photo, sticker: sticker, analysis: analysis, placeName: sample.place, spot: sample.spot)
        }
    }
}
#endif
