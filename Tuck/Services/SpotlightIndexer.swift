import AppIntents
import CoreSpotlight
import OSLog
import SwiftUI
import UniformTypeIdentifiers

nonisolated struct SpotlightIndexer: ItemIndexing {
    func index(_ items: [ItemSnapshot]) async {
        guard !items.isEmpty else { return }
        TuckShortcuts.updateAppShortcutParameters()
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        do {
            try await CSSearchableIndex.default().indexSearchableItems(items.map(Self.searchableItem))
        } catch {
            Logger().error("Could not index Stash items: \(error.localizedDescription, privacy: .private)")
        }
    }

    func remove(_ ids: [UUID]) async {
        guard !ids.isEmpty else { return }
        TuckShortcuts.updateAppShortcutParameters()
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        do {
            try await CSSearchableIndex.default().deleteSearchableItems(withIdentifiers: ids.map(\.uuidString))
        } catch {
            Logger().error("Could not remove Stash items from Spotlight: \(error.localizedDescription, privacy: .private)")
        }
    }

    private static func searchableItem(_ item: ItemSnapshot) -> CSSearchableItem {
        // Only expose the name, location and search terms. In particular, keep
        // document text, notes, photos and thumbnails out of the system index.
        let attributes = CSSearchableItemAttributeSet(contentType: .item)
        let location = [item.placeName, item.spot].compactMap { $0?.trimmed }.filter { !$0.isEmpty }
        attributes.title = item.title
        attributes.displayName = item.title
        attributes.contentDescription = location.joined(separator: " · ")
        attributes.keywords = item.tags + item.aliases + location + [item.kind.label]
        attributes.contentCreationDate = item.createdAt
        attributes.contentModificationDate = item.updatedAt
        let result = CSSearchableItem(uniqueIdentifier: item.id.uuidString, domainIdentifier: "items",
                                      attributeSet: attributes)
        result.expirationDate = .distantFuture
        return result
    }
}

extension View {
    func handlesTuckLinks() -> some View {
        onContinueUserActivity(CSSearchableItemActionType) { activity in
            guard let value = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                  let id = UUID(uuidString: value) else { return }
            AppServices.shared.router.openLinkedItem(id)
        }
    }
}

extension AppRouter {
    func openLinkedItem(_ id: UUID) {
        isSearching = false
        isCapturing = false
        if path.last != .item(id) { open(.item(id)) }
    }
}
