import SwiftData
import SwiftUI

struct ItemDetailView: View {
    let itemID: UUID
    @Query private var matches: [Item]

    init(itemID: UUID) {
        self.itemID = itemID
        _matches = Query(filter: #Predicate<Item> { $0.id == itemID })
    }

    var body: some View {
        Group {
            if let item = matches.first {
                DetailContents(item: item).id(itemID)
            } else {
                ContentUnavailableView {
                    VStack(spacing: Theme.Space.m) {
                        PropCard(prop: .passport)
                        Text("This item is gone").font(.display(.title2))
                    }
                } description: {
                    Text("Go back to find another item.")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DetailContents: View {
    let item: Item
    @Environment(ItemStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var confirmingDelete = false
    @State private var saveFailed = false
    @State private var hearts = 0

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.m) {
                DetailHero(item: item)
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    VStack(alignment: .leading, spacing: Theme.Space.s) {
                        DetailTitle(item: item)
                        DetailLocation(item: item)
                    }
                    if item.moves.count > 1 {
                        DetailTrail(moves: item.moves)
                    }
                    if !item.details.trimmed.isEmpty {
                        Text(item.details).textSelection(.enabled)
                    }
                    DetailFacts(item: item)
                    Divider()
                    ItemRemindersSection(item: item)
                    Divider()
                    deleteButton
                }
                .padding(.horizontal, 20)
                .padding(.bottom, Theme.Space.xl)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Theme.ink)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    save {
                        item.isFavorite.toggle()
                        try store.commit(item)
                        if item.isFavorite { hearts += 1 }
                    }
                } label: {
                    Label(item.isFavorite ? "Remove from favourites" : "Add to favourites",
                          systemImage: item.isFavorite ? "heart.fill" : "heart")
                        .contentTransition(reduced ? .opacity : .symbolEffect(.replace))
                        .symbolEffect(.bounce.up, options: .speed(1.3), value: reduced ? 0 : hearts)
                }
                .animation(reduced ? Motion.reduced : Motion.snappy, value: item.isFavorite)
                .sensoryFeedback(.selection, trigger: item.isFavorite)
            }
        }
        .alert("Couldn’t save the change", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check your iPhone storage and try again.")
        }
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            confirmingDelete = true
        } label: {
            Text("Delete item")
                .frame(minHeight: 44)
                .foregroundStyle(Theme.coral)
                .contentShape(.rect)
        }
        .confirmationDialog("Delete \(item.title)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete item", role: .destructive) {
                save {
                    try store.delete(item)
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes the photo, sticker, history and reminders. You can’t undo it.")
        }
    }

    private func save(_ action: () throws -> Void) {
        do { try action() }
        catch {
            saveFailed = true
        }
    }
}

private struct DetailTitle: View {
    let item: Item
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(ItemStore.self) private var store
    @State private var editing = false
    @State private var draft = ""
    @FocusState private var focused: Bool
    @State private var failed = false

    var body: some View {
        Group {
            if editing {
                HStack(spacing: Theme.Space.s) {
                    TextField("Item name", text: $draft)
                        .font(.display(.title3))
                        .focused($focused)
                        .submitLabel(.done)
                        .onSubmit(save)
                        .onAppear { focused = true }
                        .accessibilityLabel("Item name")
                    Button {
                        editing = false
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(Theme.inkSoft)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Cancel rename")
                    Button(action: save) {
                        Image(systemName: "checkmark")
                            .foregroundStyle(Theme.accent)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .disabled(draft.trimmed.isEmpty)
                    .accessibilityLabel("Save name")
                }
                .alert("Couldn’t rename this item", isPresented: $failed) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text("Check your iPhone storage and try again.")
                }
            } else {
                Button {
                    draft = item.title
                    editing = true
                } label: {
                    HStack(spacing: Theme.Space.s) {
                        Text(item.title)
                            .font(typeSize.isAccessibilitySize ? .title3.bold() : .display(.title3))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .foregroundStyle(Theme.ink)
                        Image(systemName: "pencil")
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .foregroundStyle(Theme.accent)
                    }
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(item.title)
                .accessibilityHint("Renames this item.")
                .accessibilityAddTraits(.isHeader)
            }
        }
    }

    private func save() {
        guard !draft.trimmed.isEmpty else {
            focused = true
            return
        }
        do {
            if item.title != draft.trimmed {
                item.title = draft.trimmed
                try store.commit(item)
            }
            editing = false
        } catch {
            failed = true
        }
    }
}
