import SwiftUI

/// A result keeps one sticker and one zoom source when it expands into an answer.
struct SearchResult: View {
    let item: Item
    let reason: String?
    let answer: SearchAnswer?
    let open: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let expanded = answer != nil
        Button(action: open) {
            ZStack(alignment: .topLeading) {
                if let answer {
                    SearchHero(item: item, answer: answer)
                        .transition(.opacity)
                } else {
                    row.transition(.opacity)
                }
                if !expanded || !typeSize.isAccessibilitySize {
                    StickerView(item: item, maxPixel: 540)
                        .frame(width: 164, height: 164)
                        .scaleEffect(expanded ? 1 : 76.0 / 164)
                        .frame(width: expanded ? 164 : 76, height: expanded ? 164 : 76)
                        .padding(.leading, expanded ? Theme.Space.m : 0)
                        .padding(.top, expanded ? 10 : 0)
                        .accessibilityHidden(true)
                }
            }
            .multilineTextAlignment(.leading)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityHint("Opens item")
    }

    private var row: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(item.title).font(.headline)
            if !item.whereabouts.isEmpty { Text(item.whereabouts) }
            if let reason, !reason.isEmpty {
                Text(reason)
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.leading, 76 + Theme.Space.m)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
    }
}

private struct SearchHero: View {
    let item: Item
    let answer: SearchAnswer

    @Environment(AppServices.self) private var services
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var photo: UIImage?
    @State private var settled = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            if !typeSize.isAccessibilitySize {
                scene.padding(.bottom, Theme.Space.s)
            }
            Text(answer.headline)
                .font(typeSize.isAccessibilitySize ? .title2.bold() : .display(.title2))
                .foregroundStyle(Theme.accent)
                .fixedSize(horizontal: false, vertical: true)
            Text(answer.detail)
                .font(.body)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if typeSize.isAccessibilitySize {
                StickerView(item: item).frame(width: 132, height: 132)
            }
        }
        .padding(.bottom, Theme.Space.m)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.title). \(answer.headline). \(answer.detail)")
        .task(id: item.photoFile) {
            guard !typeSize.isAccessibilitySize else { return }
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
        ZStack(alignment: .topTrailing) {
            Theme.sunken
                .frame(height: 184)
                .overlay {
                    if let photo {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFill()
                            .blur(radius: 7)
                            .opacity(item.stickerFile == nil ? 0.20 : 0.46)
                            .overlay {
                                LinearGradient(colors: [Theme.sunken.opacity(0.84), .clear],
                                               startPoint: .leading, endPoint: .trailing)
                            }
                    }
                }
                .clipShape(.rect(cornerRadius: Theme.Radius.m))

            if item.place != nil || !item.spot.isEmpty {
                ViewThatFits(in: .horizontal) {
                    tag.fixedSize()
                        .padding(.leading, 148)
                        .frame(height: 184, alignment: .bottom)
                        .offset(y: 5)
                    tag.padding(.top, 184 + Theme.Space.s)
                }
                .padding(.trailing, Theme.Space.m)
            }
        }
    }

    @ViewBuilder private var tag: some View {
        if let text = item.place?.name ?? (item.spot.isEmpty ? nil : item.spot) {
            PlaceTag(text: text, symbol: item.place?.symbol ?? "mappin", swing: -17)
                .opacity(settled ? 1 : 0)
        }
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
                            .foregroundStyle(Theme.accent)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Clear recent searches")
                }
                ForEach(Array(recent.enumerated()), id: \.element) { index, text in
                    prompt(text).arrive(index: index)
                }
            }
            if !questions.isEmpty {
                heading("Try asking")
                    .padding(.top, recent.isEmpty ? 0 : Theme.Space.l)
                ForEach(Array(questions.enumerated()), id: \.element) { index, text in
                    prompt(text).arrive(index: recent.count + index)
                }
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
