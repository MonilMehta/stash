import SwiftData
import SwiftUI

struct DrawerPlaceEditor: View {
    let place: Place?
    @Environment(\.dismiss) private var dismiss
    @Environment(ItemStore.self) private var store
    @Query private var places: [Place]
    @ScaledMetric(relativeTo: .title3) private var symbolSize: CGFloat = 48
    @State private var name: String
    @State private var symbol: String?
    @State private var saveFailed = false
    @FocusState private var editingName: Bool

    init(place: Place? = nil) {
        self.place = place
        _name = State(initialValue: place?.name ?? "")
        _symbol = State(initialValue: place?.symbol)
    }

    private var selectedSymbol: String { symbol ?? Place.symbol(for: name.trimmed) }

    private var duplicate: Bool {
        places.contains {
            $0.id != place?.id && $0.name.localizedCaseInsensitiveCompare(name.trimmed) == .orderedSame
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    Text(place == nil ? "New place" : "Edit place")
                        .font(.display(.title))
                        .foregroundStyle(Theme.cobalt)
                        .accessibilityAddTraits(.isHeader)
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        TextField("Place name", text: $name)
                            .textInputAutocapitalization(.words)
                            .focused($editingName)
                            .accessibilityLabel("Place name")
                            .padding(Theme.Space.m)
                            .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.s))
                            .submitLabel(.done)
                        if duplicate {
                            Text("You already have a place with this name. Choose a different one.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.inkSoft)
                        }
                    }
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        Text("Symbol").font(.display(.headline))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: max(48, symbolSize)), spacing: Theme.Space.s)],
                                  spacing: Theme.Space.s) {
                            ForEach(Self.symbols, id: \.name) { option in
                                symbolButton(option.name, label: option.label)
                            }
                        }
                    }
                }
                .padding(20)
                .foregroundStyle(Theme.ink)
            }
            .background(Theme.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(place == nil ? "Add place" : "Save changes", action: save)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(name.trimmed.isEmpty || duplicate)
                    .padding(.horizontal, 20)
                    .padding(.vertical, Theme.Space.s)
                    .background(Theme.canvas)
            }
            .onAppear { editingName = place == nil }
            .alert("Couldn’t save the place", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Check your iPhone’s storage and try again.")
            }
        }
    }

    private func symbolButton(_ choice: String, label: String) -> some View {
        let selected = selectedSymbol == choice
        return Button {
            symbol = choice
            editingName = false
        } label: {
            Image(systemName: choice)
                .font(.title3)
                .foregroundStyle(selected ? Theme.onButter : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: max(48, symbolSize))
                .background(selected ? Theme.butter : Theme.surface, in: .rect(cornerRadius: Theme.Radius.s))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func save() {
        guard !name.trimmed.isEmpty, !duplicate else { return }
        do {
            guard let target = try place ?? store.place(named: name) else { return }
            let affectedItems = target.name != name.trimmed ? target.items : []
            target.name = name.trimmed
            target.symbol = selectedSymbol
            try store.savePlaceChanges(refreshing: affectedItems)
            dismiss()
        } catch {
            saveFailed = true
        }
    }

    private static let symbols: [(name: String, label: String)] = [
        ("archivebox.fill", "Box"), ("cabinet.fill", "Cabinet"), ("house.fill", "House"),
        ("door.left.hand.closed", "Door"), ("sofa.fill", "Sofa"), ("bed.double.fill", "Bed"),
        ("desktopcomputer", "Desk"), ("backpack.fill", "Backpack"), ("briefcase.fill", "Briefcase"),
        ("car.fill", "Car"), ("lock.fill", "Safe"), ("fork.knife", "Kitchen"),
        ("shower.fill", "Bathroom"), ("hanger", "Wardrobe"), ("books.vertical.fill", "Bookshelf"),
        ("suitcase.fill", "Suitcase"), ("folder.fill", "Folder"), ("building.2.fill", "Office")
    ]
}

extension ItemStore {
    func removePlace(_ place: Place) throws {
        let items = place.items
        let date = Date.now
        for item in items {
            item.place = nil
            item.updatedAt = date
            item.moves.append(Move(date: date, placeName: "", spot: item.spot))
        }
        context.delete(place)
        try savePlaceChanges(refreshing: items)
    }

    // ItemStore.commit saves one item at a time. Save the entire place edit
    // atomically, then update the public location fields in one index request.
    fileprivate func savePlaceChanges(refreshing items: [Item]) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        guard !items.isEmpty else { return }
        for item in items { AppServices.shared.scheduler.refreshLocation(for: item) }
        let snapshots = items.map(\.snapshot)
        Task { await SpotlightIndexer().index(snapshots) }
    }
}
