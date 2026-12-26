import AppIntents
import SwiftData
import SwiftUI

nonisolated struct ItemEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Item"
    static let defaultQuery = TuckItemQuery()

    let id: UUID
    let title: String
    let aliases: [String]
    let place: String?
    let symbol: String
    let spot: String

    @MainActor
    init(_ item: Item) {
        id = item.id
        title = item.title
        aliases = item.aliases
        place = item.place?.name
        symbol = item.place?.symbol ?? "mappin"
        spot = item.spot
    }

    var displayRepresentation: DisplayRepresentation {
        let location = [place, spot.isEmpty ? nil : spot].compactMap(\.self).joined(separator: " · ")
        return DisplayRepresentation(
            title: "\(title)",
            subtitle: location.isEmpty ? nil : "\(location)",
            synonyms: aliases.map { "\($0)" }
        )
    }

    fileprivate var answer: IntentDialog {
        if let place {
            return spot.isEmpty ? "Look in \(place)." : "Look in \(place), \(spot)."
        }
        if !spot.isEmpty { return "The saved spot is \(spot)." }
        return "There’s no saved place for \(title). Open Tuck to add one."
    }
}

nonisolated struct TuckItemQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [ItemEntity] {
        let request = FetchDescriptor<Item>(predicate: #Predicate { identifiers.contains($0.id) })
        let items = try AppServices.shared.store.context.fetch(request)
        let byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, ItemEntity($0)) })
        return identifiers.compactMap { byID[$0] }
    }

    @MainActor
    func suggestedEntities() async throws -> [ItemEntity] {
        let request = FetchDescriptor<Item>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        return try AppServices.shared.store.context.fetch(request).map { ItemEntity($0) }
    }

    func entities(matching string: String) async throws -> [ItemEntity] {
        let query = string.trimmed
        let items = try await suggestedEntities()
        guard !query.isEmpty else { return items }
        return items.filter { item in
            item.title.localizedStandardContains(query)
                || item.aliases.contains { $0.localizedStandardContains(query) }
        }
    }
}

struct FindItemIntent: AppIntent {
    static let title: LocalizedStringResource = "Find an item"
    static let description: IntentDescription? = "Hear where you put something and see its sticker."
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: "Item", requestValueDialog: "What are you looking for?")
    var item: ItemEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Find \(\.$item)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        // A shortcut can outlive a move, rename or deletion.
        guard let current = AppServices.shared.store.item(item.id) else {
            throw $item.needsValueError("That item is gone. What else should I look for?")
        }
        let saved = ItemEntity(current)
        let sticker = current.stickerFile
        let photo = current.photoFile
        // Siri snapshots the view immediately, before a StickerView task could finish.
        let images = AppServices.shared.images
        var image: UIImage?
        if let sticker { image = await images.thumbnail(sticker, maxPixel: 300) }
        let isCutout = image != nil
        if image == nil { image = await images.thumbnail(photo, maxPixel: 300) }
        return .result(dialog: saved.answer, view: TuckItemSnippet(item: saved, image: image, isCutout: isCutout))
    }
}

private struct TuckItemSnippet: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let item: ItemEntity
    let image: UIImage?
    let isCutout: Bool

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Space.s))
            : AnyLayout(HStackLayout(spacing: Theme.Space.m))
        layout {
            if let image {
                StickerImage(image: image, isCutout: isCutout)
                    .frame(width: 88, height: 88)
                    .rotationEffect(.degrees(Double(item.id.uuid.0 % 9) - 4))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Text(item.title).font(.display(.headline)).foregroundStyle(Theme.ink)
                if let place = item.place {
                    ViewThatFits(in: .horizontal) {
                        PlaceTag(text: place, symbol: item.symbol).fixedSize()
                        Text(place).font(.headline).foregroundStyle(Theme.cobalt)
                    }
                }
                if !item.spot.isEmpty {
                    Text(item.spot)
                } else if item.place == nil {
                    Text("No place saved")
                }
            }
            .foregroundStyle(Theme.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Space.m)
        .background(Theme.canvas)
        .accessibilityElement(children: .combine)
    }
}

nonisolated struct CaptureIntent: AppIntent {
    static let title: LocalizedStringResource = "Tuck away an item"
    static let description: IntentDescription? = "Open the camera to save where you put something."
    static let supportedModes: IntentModes = .foreground(.immediate)

    @MainActor
    func perform() async throws -> some IntentResult {
        let router = AppServices.shared.router
        router.isSearching = false
        router.isCapturing = true
        return .result()
    }
}

nonisolated struct TuckShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: FindItemIntent(),
            phrases: [
                "Where are my \(\.$item) in \(.applicationName)",
                "Where is my \(\.$item) in \(.applicationName)",
                "Find my \(\.$item) with \(.applicationName)",
                "Find an item in \(.applicationName)"
            ],
            shortTitle: "Find an item",
            systemImageName: "magnifyingglass"
        )
        AppShortcut(
            intent: CaptureIntent(),
            phrases: [
                "Save an item in \(.applicationName)",
                "Take a photo with \(.applicationName)",
                "Open the camera in \(.applicationName)"
            ],
            shortTitle: "Tuck away an item",
            systemImageName: "camera"
        )
    }
}
