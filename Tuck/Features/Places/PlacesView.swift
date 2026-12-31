import SwiftData
import SwiftUI

struct PlacesView: View {
    let zoom: Namespace.ID
    @Query(sort: \Place.name) private var places: [Place]
    @State private var adding = false
    @ScaledMetric private var minimumWidth: CGFloat = 136

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                Text("Places")
                    .font(.display())
                    .foregroundStyle(Theme.accent)
                    .accessibilityAddTraits(.isHeader)

                if places.isEmpty {
                    Text("Add a place like your desk or backpack. You can choose it when you stash an item.")
                        .foregroundStyle(Theme.inkSoft)
                    Button("Add a place") { adding = true }
                        .buttonStyle(PrimaryButtonStyle())
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: min(minimumWidth, 224)), spacing: Theme.Space.m,
                                                 alignment: .top)], spacing: Theme.Space.l) {
                        ForEach(places) { place in
                            NavigationLink(value: Route.place(place.id)) {
                                PlacePreview(place: place)
                                    .matchedTransitionSource(id: place.id, in: zoom)
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Space.m)
        }
        .background(Theme.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !places.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add a place", systemImage: "plus") { adding = true }
                }
            }
        }
        .sheet(isPresented: $adding) { DrawerPlaceEditor() }
    }
}

private struct PlacePreview: View {
    let place: Place

    var body: some View {
        let items = place.drawerItems
        let preview = Array(items.prefix(3))
        VStack(spacing: Theme.Space.xs) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let side = width * (preview.count == 3 ? 0.45 : preview.count == 2 ? 0.54 : 0.65)
                PlaceDrawer(symbol: place.symbol, height: proxy.size.height, open: false) {
                    HStack(spacing: -side * (preview.count == 3 ? 0.46 : 0.34)) {
                        ForEach(preview) { item in
                            let index = preview.firstIndex { $0.id == item.id } ?? 0
                            let position = Double(index) - Double(preview.count - 1) / 2
                            StickerView(item: item)
                                .frame(width: side, height: side)
                                .rotationEffect(.degrees(position * 16))
                                .offset(y: abs(position) * 9)
                        }
                    }
                    .padding(.top, width * 0.04)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .top)
                }
            }
            .aspectRatio(1.25, contentMode: .fit)
            .padding(.bottom, Theme.Space.s)
            .accessibilityHidden(true)
            Text(place.name)
                .font(.display(.headline))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Text(items.count == 1 ? "1 item" : "\(items.count) items")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

struct PlaceDetailView: View {
    let placeID: UUID
    let zoom: Namespace.ID
    @Query private var matches: [Place]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(ItemStore.self) private var store
    @State private var opened = false
    private var open: Bool { reduceMotion || opened }
    @State private var editing = false
    @State private var deleting = false
    @State private var deleteFailed = false

    init(placeID: UUID, zoom: Namespace.ID) {
        self.placeID = placeID
        self.zoom = zoom
        _matches = Query(filter: #Predicate<Place> { $0.id == placeID })
    }

    var body: some View {
        Group {
            if let place = matches.first {
                contents(of: place)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Menu("Place options", systemImage: "ellipsis") {
                                Button("Edit place", systemImage: "pencil") { editing = true }
                                Button("Delete place", systemImage: "trash", role: .destructive) { deleting = true }
                            }
                        }
                    }
                    .sheet(isPresented: $editing) { DrawerPlaceEditor(place: place) }
                    .confirmationDialog("Delete \(place.name)?", isPresented: $deleting, titleVisibility: .visible) {
                        Button("Delete place", role: .destructive) {
                            do {
                                try store.removePlace(place)
                                dismiss()
                            } catch {
                                deleteFailed = true
                            }
                        }
                    } message: {
                        Text("Your items and their spots will stay in Stash without a place.")
                    }
                    .alert("Couldn’t delete the place", isPresented: $deleteFailed) {
                        Button("OK", role: .cancel) {}
                    } message: {
                        Text("Check your iPhone’s storage and try again.")
                    }
            } else {
                ContentUnavailableView {
                    VStack(spacing: Theme.Space.m) {
                        PropCard(prop: .passport)
                        Text("This place is gone").font(.display(.title2))
                    }
                } description: {
                    Text("Go back to find your items or add a place.")
                }
            }
        }
        .background(Theme.canvas)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func contents(of place: Place) -> some View {
        let items = place.drawerItems
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        let firstRow = Array(items.prefix(columns))
        return ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                Text(place.name)
                    .font(.display())
                    .foregroundStyle(Theme.accent)
                    .accessibilityAddTraits(.isHeader)

                if items.isEmpty {
                    PlaceDrawer(symbol: place.symbol, height: 124, open: open) {
                        Spacer().frame(maxWidth: .infinity).frame(height: 124)
                    }
                    PropCard(prop: .sunglasses)
                        .padding(.top, Theme.Space.m)
                    Text("Nothing here yet")
                        .font(.display(.title2))
                    Text("Open an item and choose “Move it” to put it here.")
                        .foregroundStyle(Theme.inkSoft)
                } else {
                    // The first row rises out of the drawer. Each sticker has a single
                    // navigation source, including when it is the only one in the drawer.
                    PlaceDrawer(symbol: place.symbol, height: 208, open: open) {
                        HStack(alignment: .top, spacing: Theme.Space.m) {
                            ForEach(firstRow) { item in
                                let side = firstRow.count == 1 ? 0 : (item.id == firstRow.first?.id ? -1 : 1)
                                itemLink(item, inDrawer: true, side: side)
                            }
                        }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Theme.Space.m, alignment: .top),
                                              count: columns), spacing: Theme.Space.l) {
                        ForEach(items.dropFirst(columns)) { item in
                            itemLink(item)
                        }
                    }
                }
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.Space.m)
        }
        .opacity(reduceMotion && !opened ? 0.6 : 1)
        .sensoryFeedback(.impact(weight: .light), trigger: opened)
        .onAppear {
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) { opened = true }
        }
    }

    private func itemLink(_ item: Item, inDrawer: Bool = false, side: Int = 0) -> some View {
        NavigationLink(value: Route.item(item.id)) {
            VStack(spacing: Theme.Space.xs) {
                StickerView(item: item)
                    .frame(maxWidth: .infinity)
                    .frame(height: inDrawer ? 176 : 144)
                    .rotationEffect(.degrees(Double(side) * (open ? 10 : 3)))
                    .offset(x: -CGFloat(side) * (open ? 12 : 38), y: inDrawer && !open ? 50 : 0)
                    .matchedTransitionSource(id: item.id, in: zoom)
                    .padding(.bottom, inDrawer ? 44 : Theme.Space.s)
                    .accessibilityHidden(true)
                Text(item.title)
                    .font(.display(.headline))
                if !item.spot.isEmpty {
                    Text(item.spot)
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            .multilineTextAlignment(.center)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(PressableStyle())
    }
}

private extension Place {
    var drawerItems: [Item] {
        items.sorted { $0.updatedAt > $1.updatedAt }
    }
}

/// The front lip sits above the stickers, leaving captions and hit targets intact.
private struct PlaceDrawer<Content: View>: View {
    let symbol: String
    let height: CGFloat
    let open: Bool
    @ViewBuilder let content: Content

    var body: some View {
        content
            .background(alignment: .top) {
                RoundedRectangle(cornerRadius: Theme.Radius.m)
                    .fill(Theme.butter)
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.Radius.m)
                            .fill(Theme.onButter.opacity(0.24))
                    }
                    .padding(.top, height * 0.25)
                    .padding(.horizontal, 4)
                    .frame(height: height)
            }
            .overlay(alignment: .top) {
                DrawerFace(cornerRadius: Theme.Radius.m)
                    .fill(Theme.butter)
                    .shadow(color: Theme.onButter.opacity(0.14), radius: 4, y: 3)
                    .overlay {
                        Image(systemName: symbol)
                            .font(.system(size: min(26, height * 0.17), weight: .semibold))
                            .foregroundStyle(Theme.onButter)
                            .padding(.top, 7)
                    }
                    .frame(height: height * (open ? 0.30 : 0.48))
                    .frame(height: height, alignment: .bottom)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

/// Shallow finger pull cut out of the top edge.
private nonisolated struct DrawerFace: Shape {
    let cornerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let width = rect.width, height = rect.height
        let radius = min(cornerRadius, height / 3)
        let depth = min(10, height * 0.16)
        var path = Path()
        path.move(to: CGPoint(x: radius, y: 0))
        path.addLine(to: CGPoint(x: width * 0.28, y: 0))
        path.addCurve(to: CGPoint(x: width * 0.40, y: depth),
                      control1: CGPoint(x: width * 0.34, y: 0),
                      control2: CGPoint(x: width * 0.34, y: depth))
        path.addLine(to: CGPoint(x: width * 0.60, y: depth))
        path.addCurve(to: CGPoint(x: width * 0.72, y: 0),
                      control1: CGPoint(x: width * 0.66, y: depth),
                      control2: CGPoint(x: width * 0.66, y: 0))
        for (corner, next) in [(CGPoint(x: width, y: 0), CGPoint(x: width, y: height)),
                               (CGPoint(x: width, y: height), CGPoint(x: 0, y: height)),
                               (CGPoint(x: 0, y: height), CGPoint.zero),
                               (CGPoint.zero, CGPoint(x: radius, y: 0))] {
            path.addArc(tangent1End: corner, tangent2End: next, radius: radius)
        }
        path.closeSubpath()
        return path
    }
}
