import Foundation
nonisolated struct HybridSearch: ItemSearching {
    func hits(for query: String, in items: [ItemSnapshot]) async -> [SearchHit] {
        items.filter { $0.title.localizedCaseInsensitiveContains(query) }.map { SearchHit(id: $0.id, score: 1, reason: nil) }
    }
    func answer(for query: String, from items: [ItemSnapshot]) async -> SearchAnswer? { nil }
}
