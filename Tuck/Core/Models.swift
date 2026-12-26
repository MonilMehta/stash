import Foundation
import SwiftData

nonisolated enum ItemKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case object, document, receipt, warranty, other
    var id: String { rawValue }
    var label: String {
        switch self {
        case .object: "Thing"
        case .document: "Document"
        case .receipt: "Receipt"
        case .warranty: "Warranty"
        case .other: "Other"
        }
    }
    var symbol: String {
        switch self {
        case .object: "key.fill"
        case .document: "doc.text.fill"
        case .receipt: "receipt.fill"
        case .warranty: "checkmark.seal.fill"
        case .other: "shippingbox.fill"
        }
    }
    var isPaper: Bool { self == .document || self == .receipt || self == .warranty }
}

@Model
final class Item {
    @Attribute(.unique) var id: UUID
    var title: String
    var details: String
    var kindRaw: String
    var tags: [String]
    /// Other words a person might search for ("fob", "ignition key").
    var aliases: [String]
    /// Everything OCR read in the photo.
    var recognizedText: String
    /// File names inside ImageStore, never absolute paths.
    var photoFile: String
    var stickerFile: String?
    /// Free text within the place: "second drawer, left side".
    var spot: String
    var isFavorite: Bool
    var createdAt: Date
    var updatedAt: Date

    var merchant: String?
    var amount: String?
    var purchaseDate: Date?
    var expiryDate: Date?

    var place: Place?
    @Relationship(deleteRule: .cascade, inverse: \Move.item) var moves: [Move]
    @Relationship(deleteRule: .cascade, inverse: \Reminder.item) var reminders: [Reminder]

    var kind: ItemKind {
        get { ItemKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }

    init(id: UUID = UUID(), title: String, details: String = "", kind: ItemKind = .object,
         tags: [String] = [], aliases: [String] = [], recognizedText: String = "",
         photoFile: String, stickerFile: String? = nil, spot: String = "", place: Place? = nil,
         createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.details = details
        self.kindRaw = kind.rawValue
        self.tags = tags
        self.aliases = aliases
        self.recognizedText = recognizedText
        self.photoFile = photoFile
        self.stickerFile = stickerFile
        self.spot = spot
        self.isFavorite = false
        self.createdAt = createdAt
        self.updatedAt = createdAt
        self.place = place
        self.moves = []
        self.reminders = []
    }

    /// "Hallway · top drawer"
    var whereabouts: String {
        [place?.name, spot.isEmpty ? nil : spot].compactMap(\.self).joined(separator: " · ")
    }

    var snapshot: ItemSnapshot {
        ItemSnapshot(id: id, title: title, details: details, kind: kind, tags: tags, aliases: aliases,
                     recognizedText: recognizedText, placeName: place?.name, spot: spot,
                     merchant: merchant, amount: amount, purchaseDate: purchaseDate, expiryDate: expiryDate,
                     createdAt: createdAt, updatedAt: updatedAt, isFavorite: isFavorite)
    }
}

@Model
final class Place {
    @Attribute(.unique) var id: UUID
    var name: String
    var symbol: String
    var createdAt: Date
    @Relationship(deleteRule: .nullify, inverse: \Item.place) var items: [Item]

    init(id: UUID = UUID(), name: String, symbol: String = "archivebox.fill", createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.createdAt = createdAt
        self.items = []
    }
}

/// One entry in an item's "where has this been" history. Newest = current position.
@Model
final class Move {
    var date: Date
    var placeName: String
    var spot: String
    var item: Item?

    init(date: Date = .now, placeName: String, spot: String) {
        self.date = date
        self.placeName = placeName
        self.spot = spot
    }
}

@Model
final class Reminder {
    @Attribute(.unique) var id: UUID
    var title: String
    var date: Date
    var isDone: Bool
    var item: Item?

    init(id: UUID = UUID(), title: String, date: Date) {
        self.id = id
        self.title = title
        self.date = date
        self.isDone = false
    }
}
