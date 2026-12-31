import SwiftUI

struct EmptyCollection: View {
    let zoom: Namespace.ID
    let capture: () -> Void

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            EmptyArt()
                .frame(maxWidth: 300)

            VStack(spacing: Theme.Space.s) {
                Text("Where are my keys?")
                    .font(.display(.title2))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Take a photo and save the spot. Next time, just ask Stash.")
                    .font(.body)
                    .foregroundStyle(Theme.inkSoft)
            }
            .fixedSize(horizontal: false, vertical: true)

            Button(action: capture) {
                Text("Stash your first item")
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Theme.Space.l)
                    .padding(.vertical, Theme.Space.s)
            }
            .buttonStyle(PrimaryButtonStyle())
            .matchedTransitionSource(id: "capture", in: zoom)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 340)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.Space.l)
    }
}

private struct EmptyArt: View {
    private static let keys = UIImage(named: "keys-sticker.png")

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        IconArt(scatter: settled || reduceMotion ? 0 : 0.25) {
            if let keys = Self.keys {
                StickerImage(image: keys)
                    .padding(70)
                    .rotationEffect(.degrees(settled || reduceMotion ? -8 : -30), anchor: .top)
                    .offset(y: settled || reduceMotion ? 0 : -30)
            }
        }
        .opacity(settled ? 1 : 0)
        .onAppear {
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) { settled = true }
        }
    }
}
