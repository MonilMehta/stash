import SwiftUI

struct SearchHero: View {
    let item: Item
    let answer: SearchAnswer
    let stickers: Namespace.ID
    let open: () -> Void

    @Environment(AppServices.self) private var services
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var photo: UIImage?
    @State private var settled = false

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                scene
                    .padding(.bottom, Theme.Space.s)
                Text(answer.headline)
                    .font(.display(.title2))
                    .foregroundStyle(Theme.cobalt)
                    .fixedSize(horizontal: false, vertical: true)
                Text(answer.detail)
                    .font(.body)
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            .padding(.bottom, Theme.Space.m)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityLabel("\(item.title). \(answer.headline). \(answer.detail)")
        .accessibilityHint("Opens item")
        .task(id: item.photoFile) {
            let original = await services.images.thumbnail(item.photoFile, maxPixel: 960)
            if !Task.isCancelled {
                withAnimation(Motion.reduced) { photo = original }
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) { settled = true }
        }
    }

    private var scene: some View {
        VStack(alignment: .trailing, spacing: Theme.Space.s) {
            Theme.sunken
                .frame(height: 184)
                .overlay {
                    if let photo {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFill()
                            .opacity(item.stickerFile == nil ? 0.32 : 0.72)
                    }
                }
                .clipShape(.rect(cornerRadius: Theme.Radius.m))
                .overlay(alignment: .leading) {
                    SearchSticker(item: item, stickers: stickers, large: true)
                        .frame(width: 176, height: 176)
                        .padding(.leading, Theme.Space.m)
                }
                .overlay(alignment: .bottomTrailing) {
                    if !typeSize.isAccessibilitySize {
                        tag
                            .padding(.trailing, Theme.Space.m)
                            .offset(y: 6)
                    }
                }
            if typeSize.isAccessibilitySize { tag }
        }
    }

    @ViewBuilder private var tag: some View {
        if let text = item.place?.name ?? (item.spot.isEmpty ? nil : item.spot) {
            PlaceTag(text: text, symbol: item.place?.symbol ?? "mappin")
                .rotationEffect(.degrees(reduceMotion ? 0 : settled ? 3 : -32), anchor: .topLeading)
                .opacity(settled ? 1 : 0)
        }
    }
}

struct SearchRow: View {
    let item: Item
    let reason: String?
    let stickers: Namespace.ID
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: Theme.Space.m) {
                SearchSticker(item: item, stickers: stickers, large: false)
                    .frame(width: 76, height: 76)
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(item.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    if !item.whereabouts.isEmpty {
                        Text(item.whereabouts).foregroundStyle(Theme.ink)
                    }
                    if let reason, !reason.isEmpty {
                        Text(reason)
                            .font(.subheadline)
                            .foregroundStyle(Theme.inkSoft)
                    }
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens item")
    }
}

private struct SearchSticker: View {
    let item: Item
    let stickers: Namespace.ID
    let large: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        StickerView(item: item, maxPixel: large ? 540 : 240)
            .rotationEffect(.degrees(Double(item.id.uuid.0) / 25.5 - 5))
            .matchedGeometryEffect(id: item.id, in: stickers, properties: reduceMotion ? [] : .frame)
            .accessibilityHidden(true)
    }
}

struct SearchPrompts: View {
    let recent: [String]
    let suggestions: [ItemSnapshot]
    let search: (String) -> Void
    let clear: () -> Void

    var body: some View {
        let questions = examples
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            if !recent.isEmpty {
                HStack {
                    heading("Recent")
                    Spacer()
                    Button(action: clear) {
                        Text("Clear")
                            .foregroundStyle(Theme.cobalt)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Clear recent searches")
                }
                ForEach(recent, id: \.self) { prompt($0) }
            }
            if !questions.isEmpty {
                heading("Try asking")
                    .padding(.top, recent.isEmpty ? 0 : Theme.Space.l)
                ForEach(questions, id: \.self) { prompt($0) }
            }
        }
    }

    private var examples: [String] {
        var result: [String] = []
        for item in suggestions {
            let title = item.title.trimmed
            guard !title.isEmpty, title != "Untitled" else { continue }
            let name = title.dropFirst().first?.isLowercase == true
                ? title.prefix(1).lowercased() + title.dropFirst() : title
            let noun = name.hasPrefix("my ") || name.hasPrefix("the ") ? name : "my \(name)"
            let question = "Where did I put \(noun)?"
            guard !recent.contains(question), !result.contains(question) else { continue }
            result.append(question)
            if result.count == 3 { break }
        }
        return result
    }

    private func heading(_ title: String) -> some View {
        Text(title)
            .font(.display(.title3))
            .foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private func prompt(_ text: String) -> some View {
        Button {
            search(text)
        } label: {
            Text(text)
                .multilineTextAlignment(.leading)
                .foregroundStyle(Theme.inkSoft)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }
}
