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
                .safeAreaInset(edge: .bottom, spacing: Theme.Space.m) {
                    if !searching && !items.isEmpty {
                        HomeDock(zoom: zoom, compact: compactDock)
                            .emerge(index: 4, from: 90)
                    }
                }
                .ignoresSafeArea(.keyboard)
                .scaleEffect(searching && !reduceMotion ? 0.94 : 1)
                .opacity(searching ? 0 : 1)
                .allowsHitTesting(!searching)
                .accessibilityHidden(searching)

            if searching {
                SearchView(zoom: zoom)
                    .zIndex(2)
            }
        }
        .background(SkyBackground())
        .toolbar(.hidden, for: .navigationBar)
        // When capture succeeds, switch the background before the cover lifts.
        .animation(router.captureDismissed ? (reduceMotion ? Motion.reduced : Motion.snappy) : nil, value: searching)
        .sensoryFeedback(.impact(weight: .light), trigger: router.isCapturing) { _, capturing in capturing }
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
    @State private var landings = 0

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: Theme.Space.m) {
                    HomeHeader(zoom: zoom, empty: items.isEmpty, landings: landings)
                    if items.isEmpty {
                        EmptyCollection(zoom: zoom) { router.isCapturing = true }
                            .frame(minHeight: max(0, geometry.size.height - 112))
                            .emerge(index: 0)
                    } else {
                        HomeStickers(items: items, zoom: zoom, incoming: router.justAdded, landing: landing)
                            .padding(.bottom, Theme.Space.l)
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
        .onChange(of: router.justAdded, initial: true) { _, id in
            guard id != nil else { return }
            position.scrollTo(edge: .top)
            compactDock = false
        }
        .task(id: arrival) {
            guard let arrival else { return }
            // Let the scroll position and the hidden first tile settle for a frame.
            try? await Task.sleep(for: .milliseconds(34))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) {
                landing = arrival
            } completion: {
                if router.justAdded == arrival { router.justAdded = nil }
                if landing == arrival { landing = nil }
            }
            try? await Task.sleep(for: .milliseconds(170))
            if !Task.isCancelled { landings += 1 }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: landings)
    }

    private var arrival: UUID? {
        guard let id = router.justAdded, router.captureDismissed, !router.isCapturing, !router.isSearching,
              router.path.isEmpty, items.contains(where: { $0.id == id }) else { return nil }
        return id
    }
}

private struct HomeHeader: View {
    let zoom: Namespace.ID
    let empty: Bool
    let landings: Int

    @Environment(AppRouter.self) private var router
    @Environment(Splash.self) private var splash: Splash?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Place.createdAt, order: .reverse) private var places: [Place]
    @ScaledMetric(relativeTo: .largeTitle) private var wordmarkHeight = 56.0

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            HStack {
                // The dot hops as something new lands below it.
                Wordmark(hop: landings)
                    .frame(height: min(wordmarkHeight, 84))
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                        if splash?.phase == .gathering { splash?.headerMark = frame }
                    }
                    // The splash hands its own wordmark over right here.
                    .opacity(splash?.isShowing == true && !reduceMotion ? 0 : 1)
                    .accessibilityElement()
                    .accessibilityLabel("Stash")
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button {
                    withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) {
                        router.isWelcoming = true
                    }
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.title3)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Replay welcome")
                .emerge(index: 1, from: -12)
            }
            .foregroundStyle(Theme.accent)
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
                        .foregroundStyle(Theme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(.rect)
                    }
                    .fixedSize()
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("All places")
                }
                // Wait for the wordmark to pass over on its way up.
                .emerge(index: 5, from: 12)
                HomeReminderLink()
                    .emerge(index: 6, from: 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
