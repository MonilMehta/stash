import SwiftData
import SwiftUI

/// Lives in the same stack layer as the dock. Query edits stay below the
/// SwiftData read so a keystroke never rebuilds the library.
struct SearchView: View {
    let zoom: Namespace.ID

    @Environment(\.modelContext) private var context
    @Query(sort: \Item.createdAt, order: .reverse) private var items: [Item]
    @State private var saves = 0
    @State private var library: SearchLibrary?

    var body: some View {
        SearchScreen(zoom: zoom, library: library)
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave, object: context)) { _ in
                saves += 1
            }
            .task(id: saves) {
                // Give the field a chance to focus, then yield between batches
                // when faulting in a large library's relationships and OCR text.
                var snapshots: [ItemSnapshot] = []
                var lookup: [UUID: Item] = [:]
                for (index, item) in items.enumerated() {
                    if index.isMultiple(of: 32) {
                        await Task.yield()
                        guard !Task.isCancelled else { return }
                    }
                    guard item.modelContext != nil, !item.isDeleted else { continue }
                    snapshots.append(item.snapshot)
                    lookup[item.id] = item
                }
                if library?.snapshots != snapshots {
                    library = SearchLibrary(snapshots: snapshots, lookup: lookup)
                }
            }
    }
}

private struct SearchLibrary {
    let revision = UUID()
    let snapshots: [ItemSnapshot]
    let lookup: [UUID: Item]

    subscript(id: UUID) -> Item? {
        guard let item = lookup[id], item.modelContext != nil, !item.isDeleted else { return nil }
        return item
    }
}

private struct SearchRequest: Equatable {
    let text: String
    let revision: UUID?
}

private struct SearchResults {
    let request: SearchRequest
    let hits: [SearchHit]
    var answer: SearchAnswer?
}

private struct SearchScreen: View {
    let zoom: Namespace.ID
    let library: SearchLibrary?

    @Environment(AppRouter.self) private var router
    @Environment(AppServices.self) private var services
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("Tuck.recentSearches") private var history = Data()
    @State private var query = ""
    @State private var ranking: SearchResults?
    @State private var position = ScrollPosition()
    @State private var atTop = true
    @FocusState private var focused: Bool

    private var request: SearchRequest {
        SearchRequest(text: query.trimmed, revision: library?.revision)
    }

    var body: some View {
        VStack(spacing: 0) {
            field
            ScrollView {
                results
                    .padding(Theme.Space.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .visualEffect { view, proxy in
                        // The whole search layer follows a pull. Don't also
                        // apply the scroll view's elastic offset to its rows.
                        view.offset(y: -max(0, proxy.frame(in: .scrollView(axis: .vertical)).minY))
                    }
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollPosition($position)
            .scrollBounceBehavior(.basedOnSize)
            .onScrollGeometryChange(for: Bool.self) {
                $0.contentOffset.y + $0.contentInsets.top <= 0.5
            } action: { _, top in
                atTop = top
            }
        }
        .modifier(SearchPull(atTop: atTop, dismiss: close))
        .accessibilityAction(.escape, close)
        .onAppear { focused = true }
        .onChange(of: router.pendingQuery, initial: true) { _, value in
            guard let value else { return }
            query = value
            router.pendingQuery = nil
            focused = true
        }
        .onChange(of: query) { _, _ in
            if !atTop { position.scrollTo(edge: .top) }
        }
        .task(id: request) { [request] in await search(request) }
        .sensoryFeedback(.impact(weight: .light), trigger: ranking?.answer?.itemID) { _, id in id != nil }
    }

    private var field: some View {
        GlassEffectContainer(spacing: Theme.Space.s) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 0))
                : AnyLayout(HStackLayout(spacing: Theme.Space.s))
            layout {
                HomeSearchPill(zoom: zoom) {
                    TextField("Where did I put…", text: $query)
                        .focused($focused)
                        .submitLabel(.search)
                        .autocorrectionDisabled()
                        .foregroundStyle(Theme.ink)
                        .accessibilityLabel("Search your things")
                        .onSubmit {
                            remember(query)
                            focused = false
                        }
                    if !query.isEmpty {
                        Button {
                            query = ""
                            focused = true
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                                .foregroundStyle(Theme.inkSoft)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(.circle)
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityLabel("Clear search")
                        .padding(.trailing, -10)
                    }
                }
                Button(action: close) {
                    Text("Cancel")
                        .font(.body.weight(.medium))
                        .foregroundStyle(Theme.accent)
                        .frame(minWidth: 44, minHeight: 44)
                        .fixedSize()
                        .contentShape(.rect)
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(.horizontal, Theme.Space.m)
        .padding(.vertical, Theme.Space.s)
    }

    @ViewBuilder private var results: some View {
        if request.text.isEmpty {
            SearchPrompts(recent: recent, suggestions: library?.snapshots ?? []) { prompt in
                query = prompt
                remember(prompt)
                focused = true
            } clear: {
                history = Data()
            }
        } else if let library, let ranking {
            let currentAnswer = ranking.answer
            let hero = currentAnswer.flatMap { library[$0.itemID] }
            LazyVStack(alignment: .leading, spacing: Theme.Space.m) {
                ForEach(ranking.hits) { hit in
                    if let item = library[hit.id] {
                        SearchResult(item: item, reason: hit.reason, answer: hit.id == hero?.id ? currentAnswer : nil) {
                            open(hit.id)
                        }
                        .matchedTransitionSource(id: hit.id, in: zoom)
                        .transition(.opacity)
                    }
                }
                if hero == nil && ranking.hits.isEmpty {
                    noMatches(for: ranking.request.text)
                        .transition(.opacity)
                }
            }
            .id(reduceMotion ? hero?.id : nil)
            .allowsHitTesting(ranking.request == request)
            .accessibilityHidden(ranking.request != request)
            .transition(.opacity)
        } else {
            ProgressView("Searching…")
                .frame(maxWidth: .infinity)
        }
    }

    private func noMatches(for text: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            PropCard(prop: .headphones)
            Text("No matches for “\(text)”")
                .font(.display(.title2))
                .foregroundStyle(Theme.ink)
                .lineLimit(3)
            Text("Take a photo to remember where it is.")
                .foregroundStyle(Theme.inkSoft)
            Button {
                focused = false
                router.isCapturing = true
            } label: {
                Text("Stash it").padding(Theme.Space.s)
            }
            .buttonStyle(PrimaryButtonStyle())
            .matchedTransitionSource(id: "capture", in: zoom)
        }
        .padding(.top, Theme.Space.l)
    }

    private func search(_ request: SearchRequest) async {
        guard !Task.isCancelled else { return }
        guard let library, !request.text.isEmpty else {
            ranking = nil
            return
        }
        if ranking?.request == request, ranking?.answer != nil { return }
        let deadline = ContinuousClock.now + .milliseconds(230)
        let matches = await services.search.hits(for: request.text, in: library.snapshots)
        guard !Task.isCancelled else { return }
        if matches.isEmpty {
            // Avoid flashing an empty state between words in a question.
            do { try await Task.sleep(for: .milliseconds(140)) } catch { return }
            withAnimation(Motion.reduced) {
                ranking = SearchResults(request: request, hits: [])
            }
            return
        }
        // Edits that keep the same winner don't need a second row-to-answer
        // animation. Confirm the new answer before replacing the old one.
        if ranking?.answer?.itemID != matches.first?.id {
            withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) {
                ranking = SearchResults(request: request, hits: matches)
            }
            do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
        }
        guard !Task.isCancelled else { return }
        let result = await services.search.answer(for: request.text, from: library.snapshots)
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) {
            ranking = SearchResults(request: request, hits: matches, answer: result)
        }
    }

    private func close() {
        focused = false
        router.isSearching = false
    }

    private func open(_ id: UUID) {
        remember(query)
        focused = false
        router.open(.item(id))
    }

    private var recent: [String] {
        (try? JSONDecoder().decode([String].self, from: history)) ?? []
    }

    private func remember(_ text: String) {
        let term = text.trimmed
        guard !term.isEmpty else { return }
        let others = recent.filter { $0.localizedCaseInsensitiveCompare(term) != .orderedSame }
        if let data = try? JSONEncoder().encode([term] + others.prefix(4)) { history = data }
    }
}

/// Keep per-frame drag state on the transform, outside the results and query.
private struct SearchPull: ViewModifier {
    let atTop: Bool
    let dismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState(resetTransaction: Transaction(animation: Motion.snappy)) private var distance: CGFloat?

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .offset(y: reduceMotion ? 0 : max(0, distance ?? 0))
            .simultaneousGesture(
                DragGesture(minimumDistance: 12, coordinateSpace: .global)
                    .updating($distance) { value, offset, transaction in
                        let delta = value.translation
                        if offset == nil {
                            offset = atTop && delta.height > abs(delta.width) ? 0 : -1
                        }
                        guard offset != -1 else { return }
                        transaction.isContinuous = true
                        transaction.tracksVelocity = true
                        offset = max(0, delta.height)
                    }
                    .onEnded { value in
                        guard let distance, distance > 0 else { return }
                        if value.predictedEndTranslation.height > 100 || distance > 110 {
                            dismiss()
                        }
                    }
            )
    }
}
