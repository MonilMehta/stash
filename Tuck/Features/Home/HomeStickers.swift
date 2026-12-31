import SwiftData
import SwiftUI

struct HomeStickers: View {
    let items: [Item]
    let zoom: Namespace.ID
    let incoming: UUID?
    let landing: UUID?

    @Environment(AppRouter.self) private var router
    @Environment(ItemStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var deletion: Item?
    /// Peels off the page first. Only then is the model deleted and the gap closed.
    @State private var peeling: UUID?
    @State private var failure: String?
    @State private var changedFavorite = false
    @State private var deleted = false

    // A Layout measures all its children. Bound that work to a few rows at a time.
    private let batch = 6

    var body: some View {
        LazyVStack(spacing: Theme.Space.l) {
            ForEach(0..<((items.count + batch - 1) / batch), id: \.self) { page in
                let start = page * batch
                let group = items[start..<min(items.count, start + batch)]
                StickerLayout(page: page, typeSize: typeSize, gap: Theme.Space.m, rowGap: Theme.Space.l) {
                    ForEach(Array(group.enumerated()), id: \.element.id) { index, item in
                        let waiting = item.id == incoming && item.id != landing
                        // Reserve the landing spot during cover dismissal. Removing this
                        // child would re-pack every column twice and unload its artwork.
                        tile(item, waiting: waiting)
                            .opacity(waiting ? 0 : 1)
                            .modifier(PeelOff(peeled: item.id == peeling))
                            .emerge(index: start + index + 1)
                            .allowsHitTesting(!waiting && item.id != peeling)
                            .accessibilityHidden(waiting || item.id == peeling)
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: changedFavorite)
        .sensoryFeedback(.success, trigger: deleted)
        .confirmationDialog("Delete this item?", isPresented: Binding(
            get: { deletion != nil }, set: { if !$0 { deletion = nil } }
        ), titleVisibility: .visible, presenting: deletion) { item in
            Button("Delete", role: .destructive) { delete(item) }
            Button("Cancel", role: .cancel) {}
        } message: { item in
            Text("“\(item.title)”, its photo and its reminders will be permanently deleted.")
        }
        .alert("Couldn’t save the change", isPresented: Binding(
            get: { failure != nil }, set: { if !$0 { failure = nil } }
        ), presenting: failure) { _ in
            Button("OK") {}
        } message: { message in
            Text(message)
        }
    }

    private func tile(_ item: Item, waiting: Bool) -> some View {
        let favorite = item.isFavorite ? "Remove from favourites" : "Favourite"
        return Button {
            router.open(.item(item.id))
        } label: {
            HomeStickerLabel(item: item, waiting: waiting)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel([item.title, item.whereabouts, item.isFavorite ? "Favourite" : ""]
            .filter { !$0.isEmpty }.joined(separator: ", "))
        .accessibilityAction(named: Text(favorite)) { toggleFavorite(item) }
        .accessibilityAction(named: "Delete") { deletion = item }
        .contextMenu {
            Button(favorite, systemImage: item.isFavorite ? "heart.slash" : "heart") {
                toggleFavorite(item)
            }
            Button("Delete", systemImage: "trash", role: .destructive) { deletion = item }
        }
        .matchedTransitionSource(id: item.id, in: zoom)
    }

    private func toggleFavorite(_ item: Item) {
        do {
            try withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) {
                item.isFavorite.toggle()
                try store.commit(item)
            }
            changedFavorite.toggle()
        } catch {
            failure = "Your favourites are unchanged. Check your iPhone storage and try again."
        }
    }

    private func delete(_ item: Item) {
        deleted.toggle()
        withAnimation(reduceMotion ? Motion.reduced : Motion.peel, completionCriteria: .logicallyComplete) {
            peeling = item.id
        } completion: {
            withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) {
                do {
                    try store.delete(item)
                } catch {
                    failure = "The item couldn’t be deleted. Check your iPhone storage and try again."
                }
                peeling = nil
            }
        }
    }
}

/// Lifts by one corner, then comes away.
private struct PeelOff: ViewModifier {
    let peeled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let away = peeled && !reduceMotion
        content
            .rotation3DEffect(.degrees(away ? 38 : 0), axis: (1, -0.6, 0), anchor: .topLeading, perspective: 0.5)
            .rotationEffect(.degrees(away ? 14 : 0), anchor: .topLeading)
            .scaleEffect(away ? 0.86 : 1)
            .offset(x: away ? 14 : 0, y: away ? -30 : 0)
            .opacity(peeled ? 0 : 1)
    }
}

private struct HomeStickerLabel: View {
    let item: Item
    let waiting: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let heightRatio = 0.76 + CGFloat(item.id.uuid.1) / 750
        VStack(spacing: Theme.Space.xs) {
            StickerView(item: item)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .aspectRatio(1 / heightRatio, contentMode: .fit)
                .rotationEffect(.degrees(waiting && !reduceMotion ? -10 : 0))
                .scaleEffect(waiting && !reduceMotion ? 1.22 : 1)
                .offset(y: waiting && !reduceMotion ? -96 : 0)
                .glint(trigger: waiting)
                .padding(.horizontal, Theme.Space.xs)
                .padding(.bottom, Theme.Space.s)
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xs) {
                if item.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(Theme.accent)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.1).combined(with: .opacity))
                }
                Text(item.title)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
            }
            if let place = item.place {
                PlaceTag(text: place.name, symbol: place.symbol)
            } else if !item.spot.isEmpty {
                PlaceTag(text: item.spot)
            } else {
                Text("No place yet").font(.subheadline).foregroundStyle(Theme.inkSoft)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
    }
}

/// Each run starts with offset columns of different widths. Pack the shortest
/// column next, including the measured title and tag in its height.
private struct StickerLayout: Layout {
    let page: Int
    let typeSize: DynamicTypeSize
    let gap: CGFloat
    let rowGap: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 360
        return CGSize(width: width, height: arrange(width: width, subviews: subviews))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        _ = arrange(width: bounds.width, subviews: subviews, origin: bounds.origin)
    }

    private func arrange(width: CGFloat, subviews: Subviews, origin: CGPoint? = nil) -> CGFloat {
        let columns = typeSize.isAccessibilitySize ? 1 : (width >= 394 && typeSize <= .large ? 3 : 2)
        let unit = max(0, (width - CGFloat(columns - 1) * gap) / CGFloat(columns))
        let bias = unit * (page.isMultiple(of: 2) ? 0.065 : -0.065)
        let widths = columns == 1 ? [unit] : columns == 2 ? [unit + bias, unit - bias] : [unit, unit - bias, unit + bias]
        var heights: [CGFloat] = columns == 1 ? [0] : (columns == 2 ? [0, 30] : [0, 32, 10])
        for view in subviews {
            let column = heights.indices.min { heights[$0] < heights[$1] } ?? 0
            let proposal = ProposedViewSize(width: widths[column], height: nil)
            if let origin {
                let x = widths.prefix(column).reduce(0, +) + CGFloat(column) * gap
                view.place(at: CGPoint(x: origin.x + x, y: origin.y + heights[column]), proposal: proposal)
            }
            heights[column] += view.sizeThatFits(proposal).height + rowGap
        }
        return max(0, (heights.max() ?? 0) - rowGap)
    }
}
