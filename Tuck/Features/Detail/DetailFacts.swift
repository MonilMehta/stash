import SwiftUI
import UniformTypeIdentifiers

struct DetailFacts: View {
    let item: Item

    var body: some View {
        if item.kind.isPaper || item.expiryDate != nil {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Text(item.kind.isPaper ? item.kind.label : "Expiry")
                    .font(.display(.title3))
                    .accessibilityAddTraits(.isHeader)

                if let merchant = item.merchant, !merchant.trimmed.isEmpty {
                    fact("Merchant", merchant)
                }
                if let amount = item.amount, !amount.trimmed.isEmpty {
                    fact("Amount", amount)
                }
                if let date = item.purchaseDate {
                    fact("Purchased", date.formatted(date: .abbreviated, time: .omitted))
                }
                if let expiry = item.expiryDate {
                    TimelineView(.everyMinute) { context in
                        let calendar = Calendar.current
                        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: context.date),
                                                           to: calendar.startOfDay(for: expiry)).day ?? 0
                        VStack(alignment: .leading, spacing: Theme.Space.xs) {
                            Text(countdown(days)).font(.headline)
                                .foregroundStyle(days < 0 ? Theme.coral : Theme.cobalt)
                            Text(expiry, style: .date).foregroundStyle(Theme.inkSoft)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } else if item.merchant == nil && item.amount == nil && item.purchaseDate == nil {
                    fact("Saved", item.createdAt.formatted(date: .abbreviated, time: .omitted))
                }
            }
        }
        if !item.recognizedText.trimmed.isEmpty {
            DetailTranscript(text: item.recognizedText)
        }
        if !item.tags.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Text("Tags").font(.display(.title3)).accessibilityAddTraits(.isHeader)
                DetailWrap(spacing: Theme.Space.s) {
                    ForEach(item.tags.enumerated(), id: \.offset) { _, tag in
                        Text(tag)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.sunken, in: .rect(cornerRadius: Theme.Radius.s))
                    }
                }
            }
        }
    }

    private func countdown(_ days: Int) -> String {
        switch days {
        case ..<(-1): "Expired \(-days) days ago"
        case -1: "Expired yesterday"
        case 0: "Expires today"
        case 1: "Expires tomorrow"
        default: "Expires in \(days) days"
        }
    }

    private func fact(_ label: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Theme.Space.s) {
                Text(label).foregroundStyle(Theme.inkSoft)
                Text(value)
            }.fixedSize()
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                Text(label).foregroundStyle(Theme.inkSoft)
                Text(value)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct DetailTranscript: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var expanded = false
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Button {
                withAnimation(reduced ? Motion.reduced : Motion.snappy) { expanded.toggle() }
            } label: {
                HStack {
                    Text("Text in photo").font(.display(.title3))
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .foregroundStyle(Theme.cobalt)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(PressableStyle())
            .accessibilityValue(expanded ? "Expanded" : "Collapsed")
            if expanded {
                Text(text)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
                Button {
                    UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: text]], options: [.localOnly: true])
                    copied = true
                } label: {
                    Label(copied ? "Copied" : "Copy text", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .foregroundStyle(Theme.cobalt)
                        .frame(minHeight: 44)
                }
                .sensoryFeedback(.success, trigger: copied) { _, value in value }
                .task(id: copied) {
                    guard copied else { return }
                    try? await Task.sleep(for: .seconds(2))
                    copied = false
                }
            }
        }
    }
}

struct DetailTrail: View {
    let moves: [Move]
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var showAll = false

    var body: some View {
        // The newest record is already represented by the large location tag.
        let previous = moves.sorted { $0.date > $1.date }.dropFirst()
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("Previously").font(.display(.headline)).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(previous.prefix(showAll ? previous.count : 2)) { move in
                    let location = [move.placeName, move.spot].filter { !$0.isEmpty }.joined(separator: " · ")
                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        Text(location.isEmpty ? "No place saved" : location).font(.subheadline)
                        Text(move.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.footnote)
                            .foregroundStyle(Theme.inkSoft)
                    }
                    .padding(.bottom, Theme.Space.s)
                    .padding(.leading, 20)
                    .background(alignment: .topLeading) {
                        ZStack(alignment: .top) {
                            Rectangle().fill(Theme.inkSoft.opacity(0.25)).frame(width: 1)
                            Circle().fill(Theme.inkSoft).frame(width: 7, height: 7).padding(.top, 6)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            if previous.count > 2 {
                Button {
                    withAnimation(reduced ? Motion.reduced : Motion.snappy) { showAll.toggle() }
                } label: {
                    Text(showAll ? "Show less" : "Show all moves")
                        .foregroundStyle(Theme.cobalt)
                        .frame(minHeight: 44)
                }
            }
        }
    }
}
