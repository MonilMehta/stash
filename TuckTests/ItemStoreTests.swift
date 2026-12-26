import CoreGraphics
import Foundation
import SwiftData
import Testing
@testable import Tuck

@MainActor final class ItemStoreTests {
    let container: ModelContainer
    let store: ItemStore
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)

    init() throws {
        container = try ModelContainer(for: Item.self, Place.self, Move.self, Reminder.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = ItemStore(context: container.mainContext, images: ImageStore(directory: directory),
                          scheduler: NoScheduler(), indexer: NoIndexer())
    }

    deinit { try? FileManager.default.removeItem(at: directory) }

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

    @Test func renamingAPlaceUpdatesTheCurrentMoveAndPreservesEarlierVisits() throws {
        let item = try store.add(photo: .pixel, sticker: nil, analysis: .empty, placeName: "Desk", spot: "Left")
        try store.move(item, to: "Shelf", spot: "")
        try store.move(item, to: "Desk", spot: "Right")
        let place = try #require(item.place)
        try store.updatePlace(place, name: " Office ", symbol: "desktopcomputer")
        #expect(item.whereabouts == "Office · Right")
        #expect(item.moves.sorted { $0.date < $1.date }.map(\.placeName) == ["Desk", "Shelf", "Office"])

        try store.removePlace(place)
        #expect(item.place == nil)
        #expect(item.whereabouts == "Right")
        #expect(item.moves.sorted { $0.date < $1.date }.map(\.placeName) == ["Desk", "Shelf", "Office", ""])
    }

    @Test func deletingACaptureRemovesFilesAndRemindersButKeepsItsPlace() async throws {
        let item = try await store.addFromCapture(photo: .pixel, sticker: .pixel, analysis: .empty,
                                                  placeName: "Safe", spot: "")
        let photo = directory.appending(path: item.photoFile)
        let sticker = directory.appending(path: try #require(item.stickerFile))
        #expect(FileManager.default.fileExists(atPath: photo.path))
        #expect(FileManager.default.fileExists(atPath: sticker.path))
        try await store.addReminder(to: item, title: "Check", date: .distantFuture)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Reminder>()) == 1)
        try store.delete(item)
        #expect(!FileManager.default.fileExists(atPath: photo.path))
        #expect(!FileManager.default.fileExists(atPath: sticker.path))
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Item>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Move>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Reminder>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Place>()) == 1)
    }

    @Test func cancelledCaptureLeavesNoFilesOrRecords() async throws {
        let capture = Task {
            _ = try await store.addFromCapture(photo: .pixel, sticker: .pixel, analysis: .empty,
                                               placeName: "Desk", spot: "")
        }
        capture.cancel()
        do {
            try await capture.value
            Issue.record("Cancelled capture unexpectedly saved")
        } catch is CancellationError {}
        #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Item>()) == 0)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Place>()) == 0)
    }

    @Test func reminderCanBeCompletedAndRestoredWithoutNotificationPermission() async throws {
        let item = try store.add(photo: .pixel, sticker: nil, analysis: .empty, placeName: "Desk", spot: "")
        let authorized = try await store.addReminder(to: item, title: "Renew", date: .distantFuture)
        #expect(!authorized)
        let reminder = try #require(item.reminders.first)
        try store.setDone(reminder, true)
        #expect(reminder.isDone)
        #expect(!store.context.hasChanges)
        try store.setDone(reminder, false)
        #expect(!reminder.isDone)
        #expect(!store.context.hasChanges)
        try store.delete(reminder)
        #expect(item.reminders.isEmpty)
        #expect(try store.context.fetchCount(FetchDescriptor<Item>()) == 1)
    }

    @Test func dateOnlyReminderIsStillUpcomingBeforeNine() throws {
        let calendar = Calendar(identifier: .gregorian)
        let day = try #require(calendar.date(from: DateComponents(year: 2030, month: 3, day: 5)))
        let delivery = day.tuckDeliveryDate(in: calendar)
        let before = LocalReminderScheduler.deliveryComponents(for: day, now: delivery.addingTimeInterval(-1),
                                                                calendar: calendar)
        #expect(before?.hour == 9)
        #expect(LocalReminderScheduler.deliveryComponents(for: day, now: delivery, calendar: calendar) == nil)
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
