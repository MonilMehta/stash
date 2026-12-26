import CoreGraphics
import Foundation
import SwiftData

/// Every write goes through here so history, notifications and Spotlight stay in step.
@Observable
final class ItemStore {
    let context: ModelContext
    private let images: ImageStore
    private let scheduler: any ReminderScheduling
    private let indexer: any ItemIndexing

    init(context: ModelContext, images: ImageStore, scheduler: any ReminderScheduling, indexer: any ItemIndexing) {
        self.context = context
        self.images = images
        self.scheduler = scheduler
        self.indexer = indexer
    }

    @discardableResult
    func add(photo: CGImage, sticker: CGImage?, analysis: CaptureAnalysis, placeName: String, spot: String) throws -> Item {
        let photoFile = try images.savePhoto(photo)
        let stickerFile = try sticker.map(images.saveSticker)
        let item = Item(title: analysis.title.isEmpty ? "Untitled" : analysis.title, details: analysis.details,
                        kind: analysis.kind, tags: analysis.tags, aliases: analysis.aliases,
                        recognizedText: analysis.recognizedText, photoFile: photoFile, stickerFile: stickerFile,
                        spot: spot.trimmed)
        item.merchant = analysis.document?.merchant
        item.amount = analysis.document?.amount
        item.purchaseDate = analysis.document?.purchaseDate
        item.expiryDate = analysis.document?.expiryDate
        context.insert(item)
        item.place = try place(named: placeName)
        item.moves.append(Move(placeName: item.place?.name ?? "", spot: item.spot))
        try commit(item)
        return item
    }

    func move(_ item: Item, to placeName: String, spot: String) throws {
        item.place = try place(named: placeName)
        item.spot = spot.trimmed
        item.moves.append(Move(placeName: item.place?.name ?? "", spot: item.spot))
        try commit(item)
    }

    /// Call after editing an item's fields directly.
    func commit(_ item: Item) throws {
        item.updatedAt = .now
        try context.save()
        let snapshot = item.snapshot
        Task { await indexer.index([snapshot]) }
    }

    func delete(_ item: Item) throws {
        let id = item.id, files = [item.photoFile, item.stickerFile], reminderIDs = item.reminders.map(\.id)
        context.delete(item)
        try context.save()
        images.delete(files)
        Task {
            await indexer.remove([id])
            for reminder in reminderIDs { await scheduler.cancel(id: reminder) }
        }
    }

    /// Returns false when notifications are off; the reminder is still saved and shown in the app.
    @discardableResult
    func addReminder(to item: Item, title: String, date: Date) async throws -> Bool {
        let reminder = Reminder(title: title, date: date)
        item.reminders.append(reminder)
        try context.save()
        guard await scheduler.requestAuthorization() else { return false }
        await scheduler.schedule(id: reminder.id, itemID: item.id, title: title, body: item.whereabouts, date: date)
        return true
    }

    func setDone(_ reminder: Reminder, _ done: Bool) throws {
        reminder.isDone = done
        try context.save()
        let id = reminder.id
        if done {
            Task { await scheduler.cancel(id: id) }
        } else if reminder.date > .now, let item = reminder.item {
            let (itemID, title, body, date) = (item.id, reminder.title, item.whereabouts, reminder.date)
            Task { await scheduler.schedule(id: id, itemID: itemID, title: title, body: body, date: date) }
        }
    }

    func delete(_ reminder: Reminder) throws {
        let id = reminder.id
        context.delete(reminder)
        try context.save()
        Task { await scheduler.cancel(id: id) }
    }

    func item(_ id: UUID) -> Item? {
        try? context.fetch(FetchDescriptor<Item>(predicate: #Predicate { $0.id == id })).first
    }

    /// Finds a place ignoring case, or creates it. Blank names mean "no place".
    func place(named name: String) throws -> Place? {
        let name = name.trimmed
        guard !name.isEmpty else { return nil }
        let all = try context.fetch(FetchDescriptor<Place>())
        if let match = all.first(where: { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }) { return match }
        let place = Place(name: name, symbol: Place.symbol(for: name))
        context.insert(place)
        return place
    }
}

extension Place {
    static func symbol(for name: String) -> String {
        let name = name.lowercased()
        let table: [(String, [String])] = [
            ("car.fill", ["car", "garage", "glove"]),
            ("bed.double.fill", ["bed", "night"]),
            ("fork.knife", ["kitchen", "pantry", "fridge"]),
            ("desktopcomputer", ["desk", "office", "study"]),
            ("backpack.fill", ["bag", "backpack", "suitcase"]),
            ("shower.fill", ["bath"]),
            ("sofa.fill", ["living", "lounge", "sofa"]),
            ("door.left.hand.closed", ["hall", "entry", "door"]),
            ("cabinet.fill", ["drawer", "cabinet", "cupboard", "closet", "wardrobe"]),
            ("lock.fill", ["safe", "locker"]),
        ]
        return table.first { $0.1.contains { name.contains($0) } }?.0 ?? "archivebox.fill"
    }
}

nonisolated extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
