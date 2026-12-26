import SwiftData
import SwiftUI

struct HomeView: View {
    let zoom: Namespace.ID

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Item.createdAt, order: .reverse) private var items: [Item]
    @Namespace private var inactiveZoom
    @State private var compactDock = false

    var body: some View {
        let searching = router.isSearching
        ZStack(alignment: .bottom) {
            // Only the visible layer should claim the navigation zoom sources.
            HomeCollection(items: items, zoom: searching ? inactiveZoom : zoom, compactDock: $compactDock)
                .ignoresSafeArea(.keyboard)
                .scaleEffect(searching && !reduceMotion ? 0.94 : 1)
                .opacity(searching ? 0 : 1)
                .allowsHitTesting(!searching)
                .accessibilityHidden(searching)

            if searching {
                SearchView(zoom: zoom)
                    .zIndex(2)
            } else if !items.isEmpty {
                HomeDock(zoom: zoom, compact: compactDock)
                    .ignoresSafeArea(.keyboard)
                    .zIndex(1)
            }
        }
        .background(Theme.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .animation(reduceMotion ? Motion.reduced : Motion.snappy, value: searching)
        .sensoryFeedback(.impact(weight: .light), trigger: router.isCapturing) { _, capturing in capturing }
        .onChange(of: router.justAdded, initial: true) { _, id in
            if id != nil { router.isSearching = false }
        }
    }
}

private struct HomeCollection: View {
    let items: [Item]
    let zoom: Namespace.ID
    @Binding var compactDock: Bool

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position = ScrollPosition()
    @State private var landing: UUID?
    @State private var landed = false

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: Theme.Space.m) {
                    HomeHeader(zoom: zoom, empty: items.isEmpty)
                    if items.isEmpty {
                        EmptyCollection(zoom: zoom) { router.isCapturing = true }
                            .frame(minHeight: max(0, geometry.size.height - 112))
                    } else {
                        HomeStickers(items: items, zoom: zoom, incoming: router.justAdded, landing: landing)
                            .padding(.bottom, 100)
                    }
                }
                .padding(.horizontal, Theme.Space.m)
            }
            .scrollPosition($position)
            .scrollBounceBehavior(.basedOnSize)
            .onScrollGeometryChange(for: Int.self) { geometry in
                let offset = geometry.contentOffset.y + geometry.contentInsets.top
                let bottom = geometry.contentSize.height + geometry.contentInsets.bottom
                    + geometry.contentInsets.top - geometry.containerSize.height
                return Int(max(0, min(bottom, offset)) / 18)
            } action: { previous, current in
                let compact = current > 2 && current > previous
                if compact != compactDock { compactDock = compact }
            }
        }
        .task(id: arrival) {
            guard let arrival else { return }
            position.scrollTo(edge: .top)
            compactDock = false
            // Warm the same thumbnail the tile will use while the cover lifts.
            if let item = items.first(where: { $0.id == arrival }) {
                _ = await ImageStore.shared.thumbnail(item.stickerFile ?? item.photoFile, maxPixel: 500)
            }
            try? await Task.sleep(for: .milliseconds(60))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) {
                landing = arrival
            } completion: {
                if router.justAdded == arrival { router.justAdded = nil }
                if landing == arrival { landing = nil }
            }
            try? await Task.sleep(for: .milliseconds(170))
            if !Task.isCancelled { landed.toggle() }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: landed)
    }

    private var arrival: UUID? {
        guard let id = router.justAdded, !router.isCapturing, !router.isSearching,
              router.path.isEmpty, items.contains(where: { $0.id == id }) else { return nil }
        return id
    }
}

private struct HomeHeader: View {
    let zoom: Namespace.ID
    let empty: Bool

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Place.createdAt, order: .reverse) private var places: [Place]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text("Tuck")
                .font(.display())
                .foregroundStyle(Theme.cobalt)
                .accessibilityAddTraits(.isHeader)
                .padding(.vertical, Theme.Space.s)
                .visualEffect { [reduceMotion] view, proxy in
                    let y = proxy.frame(in: .scrollView(axis: .vertical)).minY
                    let collapse = min(1, max(0, -y / max(1, proxy.size.height)))
                    return view
                        .scaleEffect(reduceMotion ? 1 : 1 - collapse * 0.28, anchor: .bottomLeading)
                        .opacity(1 - collapse)
                }
            if !empty || !places.isEmpty {
                HStack(spacing: Theme.Space.s) {
                    ScrollView(.horizontal) {
                        LazyHStack(spacing: Theme.Space.s) {
                            ForEach(places) { place in
                                Button {
                                    router.open(.place(place.id))
                                } label: {
                                    PlaceTag(text: place.name, symbol: place.symbol)
                                        .frame(minWidth: 44, minHeight: 44)
                                        .contentShape(.capsule)
                                }
                                .buttonStyle(PressableStyle())
                                .accessibilityLabel(place.name)
                                .matchedTransitionSource(id: place.id, in: zoom)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize)
                    Button {
                        router.open(.places)
                    } label: {
                        HStack(spacing: Theme.Space.xs) {
                            Text(places.isEmpty ? "Places" : "All")
                            Image(systemName: "chevron.forward").font(.caption.bold())
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.cobalt)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(.rect)
                    }
                    .fixedSize()
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("All places")
                }
                HomeReminderLink()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
