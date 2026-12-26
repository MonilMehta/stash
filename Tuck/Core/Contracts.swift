import CoreGraphics
import Foundation

// Shared seams between features. Everything here is a Sendable value or a protocol;
// feature code depends on these, never on another feature's concrete types.

nonisolated struct ItemSnapshot: Sendable, Identifiable, Hashable, Codable {
    var id: UUID
    var title: String
    var details: String
    var kind: ItemKind
    var tags: [String]
    var aliases: [String]
    var recognizedText: String
    var placeName: String?
    var spot: String
    var merchant: String?
    var amount: String?
    var purchaseDate: Date?
    var expiryDate: Date?
    var createdAt: Date
    var updatedAt: Date
    var isFavorite: Bool
}

// MARK: Analysis

nonisolated struct DocumentFacts: Sendable, Equatable {
    var merchant: String?
    var amount: String?
    var purchaseDate: Date?
    /// Warranty end, passport expiry, bill due date: the date worth reminding about.
    var expiryDate: Date?
}

nonisolated struct CaptureAnalysis: Sendable, Equatable {
    var title: String
    var details: String
    var kind: ItemKind
    var tags: [String]
    var aliases: [String]
    var recognizedText: String
    /// Only set when the photo itself shows it ("Desk drawer"). Never invented.
    var suggestedPlace: String?
    var suggestedSpot: String?
    var document: DocumentFacts?

    static let empty = CaptureAnalysis(title: "", details: "", kind: .object, tags: [], aliases: [],
                                       recognizedText: "", suggestedPlace: nil, suggestedSpot: nil, document: nil)
}

/// Emitted in roughly this order. `finished` always arrives unless the stream throws.
nonisolated enum AnalysisEvent: Sendable {
    /// Normalised (0...1, top-left origin) boxes of text lines, for the scanning overlay.
    case textRegions([CGRect])
    /// Transparent-background cutout, plus its normalised frame in the source photo.
    case sticker(CGImage, frame: CGRect)
    /// Partial result while the model is still generating.
    case draft(CaptureAnalysis)
    case finished(CaptureAnalysis)
}

nonisolated protocol PhotoAnalyzing: Sendable {
    /// `image` is already upright. `knownPlaces` lets the model reuse the user's own names.
    func analyze(_ image: CGImage, knownPlaces: [String]) -> AsyncThrowingStream<AnalysisEvent, any Error>
}

// MARK: Search

nonisolated struct SearchHit: Sendable, Identifiable, Hashable {
    var id: UUID
    var score: Double
    /// Short human reason when it is not the title: "Text in photo: Croma", "Also: fob".
    var reason: String?
}

nonisolated struct SearchAnswer: Sendable, Equatable {
    var itemID: UUID
    /// "Hallway, top drawer"
    var headline: String
    /// "You put your car keys there on Tuesday."
    var detail: String
}

nonisolated protocol ItemSearching: Sendable {
    /// Fast enough for every keystroke. Best first. Empty query returns [].
    func hits(for query: String, in items: [ItemSnapshot]) async -> [SearchHit]
    /// Called when typing settles. Must only state facts present in `items`; nil if unsure.
    func answer(for query: String, from items: [ItemSnapshot]) async -> SearchAnswer?
}

// MARK: System integrations

nonisolated protocol ReminderScheduling: Sendable {
    func requestAuthorization() async -> Bool
    func schedule(id: UUID, itemID: UUID, title: String, body: String, date: Date) async
    func cancel(id: UUID) async
}

nonisolated protocol ItemIndexing: Sendable {
    func index(_ items: [ItemSnapshot]) async
    func remove(_ ids: [UUID]) async
}
