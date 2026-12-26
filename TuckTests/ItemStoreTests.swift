import CoreGraphics
import Foundation
import SwiftData
import Testing
@testable import Tuck

@MainActor struct ItemStoreTests {
    let container: ModelContainer
    let store: ItemStore

    init() throws {
        container = try ModelContainer(for: Item.self, Place.self, Move.self, Reminder.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = ItemStore(context: container.mainContext, images: ImageStore(directory: .temporaryDirectory.appending(path: UUID().uuidString)),
                          scheduler: NoScheduler(), indexer: NoIndexer())
    }

    @Test func reusesPlacesIgnoringCaseAndRecordsMoves() throws {
        var analysis = CaptureAnalysis.empty
        analysis.title = "Car keys"
        let item = try store.add(photo: .pixel, sticker: nil, analysis: analysis, placeName: "Hallway", spot: " top drawer ")
        #expect(item.whereabouts == "Hallway · top drawer")
        try store.move(item, to: "Desk", spot: "")
        try store.move(item, to: "hallway", spot: "hook")
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Place>()) == 2)
        #expect(item.place?.name == "Hallway")
        #expect(item.moves.count == 3)
    }

    @Test func deletingAnItemKeepsItsPlace() throws {
        let item = try store.add(photo: .pixel, sticker: nil, analysis: .empty, placeName: "Safe", spot: "")
        try store.delete(item)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Item>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Move>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Place>()) == 1)
    }
}

nonisolated struct NoScheduler: ReminderScheduling {
    func requestAuthorization() async -> Bool { false }
    func schedule(id: UUID, itemID: UUID, title: String, body: String, date: Date) async {}
    func cancel(id: UUID) async {}
}
nonisolated struct NoIndexer: ItemIndexing {
    func index(_ items: [ItemSnapshot]) async {}
    func remove(_ ids: [UUID]) async {}
}
extension CGImage {
    static var pixel: CGImage {
        let c = CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        return c.makeImage()!
    }
}
