import SwiftData
import SwiftUI

private struct SavedLocation: Hashable {
    let name: String?
    let symbol: String
    let spot: String

    var tag: String? { name ?? (spot.isEmpty ? nil : spot) }

    init(_ item: Item) {
        name = item.place?.name
        symbol = item.place?.symbol ?? "mappin"
        spot = item.spot
    }
}

struct DetailLocation: View {
    let item: Item
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var moving = false
    @State private var previous: SavedLocation?

    var body: some View {
        let location = previous ?? SavedLocation(item)
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Space.s))
            : AnyLayout(HStackLayout(spacing: Theme.Space.m))

        VStack(alignment: .leading, spacing: Theme.Space.m) {
            ZStack(alignment: .leading) {
                Group {
                    if let name = location.tag {
                        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
                            if !typeSize.isAccessibilitySize {
                                Image(systemName: location.symbol)
                                    .font(.title2.weight(.semibold))
                                    .accessibilityHidden(true)
                            }
                            Text(name)
                                .font(.display(typeSize.isAccessibilitySize ? .title3 : .largeTitle))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(Theme.onButter)
                        .padding(.horizontal, Theme.Space.m)
                        .padding(.vertical, 10)
                        .background(Theme.butter, in: .rect(cornerRadius: Theme.Radius.m))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(location.name == nil ? "Spot, \(name)" : "Place, \(name)")
                    } else {
                        Text("No place saved")
                            .font(.display(.title))
                            .foregroundStyle(Theme.inkSoft)
                    }
                }
                .id(location)
                .transition(DetailTagTransition(reduced: reduced))
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: location)

            layout {
                if location.name != nil, !location.spot.isEmpty {
                    Text(location.spot)
                        .font(.title2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel("Spot, \(location.spot)")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id(location.spot)
                        .transition(.opacity)
                }
                Button {
                    previous = location
                    moving = true
                } label: {
                    Text("Move it")
                        .font(.headline)
                        .foregroundStyle(Theme.onCobaltFill)
                        .padding(.horizontal, Theme.Space.m)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.cobaltFill)
                .buttonBorderShape(.capsule)
                .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
            }
        }
        .sheet(isPresented: $moving) {
            // Keep the old tag visible until the sheet has uncovered it.
            withAnimation(reduced ? Motion.reduced : Motion.settle) { previous = nil }
        } content: {
            DetailMoveSheet(item: item)
        }
    }
}

private struct DetailTagTransition: Transition {
    let reduced: Bool

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .rotation3DEffect(.degrees(!reduced && phase == .didDisappear ? 90 : 0),
                              axis: (1, 0, 0), anchor: .top)
            .rotationEffect(.degrees(!reduced && phase == .willAppear ? -18 : 0), anchor: .topLeading)
            .offset(y: !reduced && phase == .willAppear ? -14 : 0)
            .opacity(phase.isIdentity ? 1 : 0)
    }
}

private struct DetailMoveSheet: View {
    let item: Item
    @Query(sort: \Place.name) private var places: [Place]
    @Environment(ItemStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selected: String
    @State private var newName = ""
    @State private var spotDraft: String?
    @State private var saveFailed = false
    @FocusState private var field: Field?
    private enum Field { case place, spot }

    init(item: Item) {
        self.item = item
        _selected = State(initialValue: item.place?.name ?? "")
    }

    private var destination: String { newName.trimmed.isEmpty ? selected : newName.trimmed }
    private var samePlace: Bool {
        destination.localizedCaseInsensitiveCompare(item.place?.name ?? "") == .orderedSame
    }
    // A different place starts blank. Keep an explicitly typed spot even if
    // the user then chooses a different chip or finishes typing the name.
    private var spot: String { spotDraft ?? (samePlace ? item.spot : "") }

    private var unchanged: Bool {
        samePlace && spot.trimmed == item.spot
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    Text("Where is it now?").font(.display(.title2))
                    DetailWrap(spacing: Theme.Space.s) {
                        ForEach(places) { place in
                            chip(place.name, symbol: place.symbol)
                        }
                        chip("", symbol: nil)
                    }
                    TextField("New place", text: $newName)
                        .focused($field, equals: .place)
                        .submitLabel(.next)
                        .onSubmit { field = .spot }
                        .accessibilityLabel("New place")
                        .padding()
                        .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.s))
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text("Spot").font(.display(.headline))
                        TextField("Top drawer, left side", text: Binding(get: { spot }, set: { spotDraft = $0 }),
                                  axis: .vertical)
                            .focused($field, equals: .spot)
                            .accessibilityLabel("Spot")
                            .padding()
                            .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.s))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.canvas)
            .foregroundStyle(Theme.ink)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button("Move it", action: save)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(unchanged)
                    .padding(.horizontal, 20)
                    .padding(.vertical, Theme.Space.s)
                    .background(Theme.canvas)
            }
            .alert("Couldn’t move this item", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Check your iPhone storage and try again.")
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.fraction(0.72), .large])
        .presentationDragIndicator(.visible)
    }

    private func chip(_ name: String, symbol: String?) -> some View {
        let chosen = newName.trimmed.isEmpty && selected == name
        return Button {
            field = nil
            newName = ""
            selected = name
        } label: {
            HStack(spacing: Theme.Space.s) {
                if let symbol { Image(systemName: symbol).accessibilityHidden(true) }
                Text(name.isEmpty ? "No place" : name)
                    .fixedSize(horizontal: false, vertical: true)
                if chosen { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(chosen ? Theme.onButter : Theme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .frame(minHeight: 44)
            .background(chosen ? Theme.butter : Theme.surface, in: .rect(cornerRadius: Theme.Radius.m))
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private func save() {
        guard !unchanged else { return }
        do {
            try store.move(item, to: destination, spot: spot)
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

/// Wrap whole labels first, then let a single long label wrap within the column.
nonisolated struct DetailWrap: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(bounds.width, subviews: subviews)
        for (subview, frame) in zip(subviews, rows.frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ width: CGFloat, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0
        var size = CGSize.zero
        for subview in subviews {
            let ideal = subview.sizeThatFits(.unspecified)
            let child = ideal.width <= width ? ideal : subview.sizeThatFits(.init(width: width, height: nil))
            if x > 0, x + child.width > width {
                x = 0
                y = size.height + spacing
            }
            let frame = CGRect(origin: CGPoint(x: x, y: y), size: child)
            frames.append(frame)
            size.width = max(size.width, frame.maxX)
            size.height = max(size.height, frame.maxY)
            x = frame.maxX + spacing
        }
        return (size, frames)
    }
}
