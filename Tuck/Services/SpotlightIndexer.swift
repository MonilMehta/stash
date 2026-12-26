import Foundation
nonisolated struct SpotlightIndexer: ItemIndexing {
    func index(_ items: [ItemSnapshot]) async {}
    func remove(_ ids: [UUID]) async {}
}
