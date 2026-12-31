import SwiftUI

/// The things on the app icon, with where each sits in its 1024 artwork (as fractions).
enum IconProp: String, CaseIterable, Identifiable {
    case passport, headphones, sunglasses, receipt

    var id: Self { self }
    var image: Image { Image("Sticker/\(rawValue)") }

    var frame: CGRect {
        switch self {
        case .passport: .icon(0, 0, 490, 506)
        case .headphones: .icon(708, 0, 546, 497)
        case .sunglasses: .icon(0, 811, 600, 443)
        case .receipt: .icon(705, 867, 548, 387)
        }
    }

    /// Each object is cut off by its own corner, so that is where it stays and leaves by.
    var corner: Alignment {
        switch self {
        case .passport: .topLeading
        case .headphones: .topTrailing
        case .sunglasses: .bottomLeading
        case .receipt: .bottomTrailing
        }
    }

    var exit: CGSize {
        CGSize(width: corner.horizontal == .leading ? -1 : 1,
               height: corner.vertical == .top ? -1 : 1)
    }
}

private extension CGRect {
    static func icon(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
        CGRect(x: x / 1254, y: y / 1254, width: width / 1254, height: height / 1254)
    }
}

/// The app icon rebuilt from its parts, so the objects can move and the centre can change.
struct IconArt<Center: View>: View {
    var scatter: CGFloat = 0
    @ViewBuilder var center: Center

    var body: some View {
        GeometryReader { space in
            let side = min(space.size.width, space.size.height)
            let shape = RoundedRectangle(cornerRadius: side * 0.22, style: .continuous)
            ZStack(alignment: .topLeading) {
                Theme.sky
                cloud(.init(x: 0.35, y: 0.115, width: 0.15, height: 0.085), side: side)
                cloud(.init(x: 0.28, y: 0.70, width: 0.25, height: 0.095), side: side)
                ForEach(IconProp.allCases) { prop in
                    place(prop.image, in: prop.frame, side: side)
                        .offset(x: prop.exit.width * scatter * side * 0.45,
                                y: prop.exit.height * scatter * side * 0.45)
                }
                center.frame(width: side, height: side)
            }
            .frame(width: side, height: side, alignment: .topLeading)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Theme.white, lineWidth: 5) }
            .shadow(color: Theme.shadow.opacity(0.2), radius: 12, y: 8)
            .position(x: space.size.width / 2, y: space.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func cloud(_ frame: CGRect, side: CGFloat) -> some View {
        place(Image("Sticker/cloud"), in: frame, side: side)
    }

    private func place(_ image: Image, in frame: CGRect, side: CGFloat) -> some View {
        image
            .resizable()
            .scaledToFit()
            .frame(width: frame.width * side, height: frame.height * side)
            .offset(x: frame.minX * side, y: frame.minY * side)
    }
}

/// One object from the icon on a small patch of sky, for places with nothing to show yet.
struct PropCard: View {
    let prop: IconProp

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var arrived = false

    var body: some View {
        // At accessibility sizes the words and the button need this room.
        if !typeSize.isAccessibilitySize {
            card.onAppear {
                guard !reduceMotion else { arrived = true; return }
                withAnimation(Motion.slide.delay(0.12)) { arrived = true }
            }
        }
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.l, style: .continuous)
        // It slides in from the corner that cuts it off.
        let out: CGFloat = arrived || reduceMotion ? 0 : 1
        return ZStack {
            Theme.sky
            Image("Sticker/cloud")
                .resizable()
                .scaledToFit()
                .frame(width: 62)
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: prop.corner.vertical == .top ? .bottomLeading : .topLeading)
                .padding(18)
                .offset(x: -prop.exit.width * out * 22)
            prop.image
                .resizable()
                .scaledToFit()
                .frame(width: 128, height: 124, alignment: prop.corner)
                .rotationEffect(.degrees(prop.exit.width * out * 16))
                .offset(x: prop.exit.width * out * 110, y: prop.exit.height * out * 90)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: prop.corner)
        }
        .frame(width: 164, height: 150)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Theme.white, lineWidth: 4) }
        .shadow(color: Theme.shadow.opacity(0.16), radius: 8, y: 5)
        .accessibilityHidden(true)
    }
}

/// The page behind home and the welcome: the icon's paper clouds, washed blue.
struct SkyBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { space in
            ZStack {
                Theme.canvas
                cloud(width: 104).position(x: space.size.width * 0.74, y: space.size.height * 0.10)
                cloud(width: 112).position(x: space.size.width * 0.06, y: space.size.height * 0.575)
                cloud(width: 96).position(x: space.size.width * 0.86, y: space.size.height * 0.80)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func cloud(width: CGFloat) -> some View {
        Image("Sticker/cloud")
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .colorMultiply(Theme.sky)
            .opacity(colorScheme == .dark ? 0.1 : 0.35)
    }
}

/// "stash." exactly as it is lettered on the icon. The dot is a separate piece so it can move.
struct Wordmark: View {
    /// Without its dot this is the launch screen's artwork.
    var dotted = true
    /// Each change makes the dot hop in place. Appearing drops it in from above.
    var hop = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Where the dot sits in the 1181 × 413 artwork.
    private static let dot = CGRect(x: 1038, y: 272, width: 118, height: 114)

    var body: some View {
        Image("Sticker/lettering")
            .resizable()
            .scaledToFit()
            .overlay {
                GeometryReader { space in
                    let scale = space.size.width / 1181
                    Image("Sticker/dot")
                        .resizable()
                        .modifier(DotMotion(dotted: dotted, hop: hop, still: reduceMotion))
                        .frame(width: Self.dot.width * scale, height: Self.dot.height * scale)
                        .position(x: Self.dot.midX * scale, y: Self.dot.midY * scale)
                }
            }
    }
}

/// A rubber ball on a hard floor: it lands on its lower edge and never sinks below it.
private struct DotMotion: ViewModifier {
    let dotted: Bool
    let hop: Int
    let still: Bool
    /// A dot that isn't there yet waits at the top of its fall, so it can't flash at rest.
    @State private var start: Pose

    init(dotted: Bool, hop: Int, still: Bool) {
        self.dotted = dotted
        self.hop = hop
        self.still = still
        _start = State(initialValue: dotted || still ? Pose() : .above)
    }

    private nonisolated struct Pose {
        static let above = Pose(height: 3.4, squash: -0.16)
        var height: CGFloat = 0
        var squash: CGFloat = 0
    }

    func body(content: Content) -> some View {
        content
            .keyframeAnimator(initialValue: Pose(), trigger: still ? 0 : hop) { dot, pose in
                posed(dot, pose)
            } keyframes: { _ in
                KeyframeTrack(\.squash) {
                    LinearKeyframe(0.2, duration: 0.08, timingCurve: .easeOut)
                    LinearKeyframe(-0.08, duration: 0.08, timingCurve: .easeInOut)
                    LinearKeyframe(0, duration: 0.19)
                    LinearKeyframe(0.16, duration: 0.05, timingCurve: .easeOut)
                    SpringKeyframe(0, duration: 0.3, spring: .snappy)
                }
                KeyframeTrack(\.height) {
                    LinearKeyframe(0, duration: 0.08)
                    LinearKeyframe(1.1, duration: 0.14, timingCurve: .easeOut)
                    LinearKeyframe(0, duration: 0.13, timingCurve: .easeIn)
                }
            }
            .keyframeAnimator(initialValue: start, trigger: dotted && !still) { dot, pose in
                posed(dot, pose)
            } keyframes: { _ in
                KeyframeTrack(\.squash) {
                    MoveKeyframe(Pose.above.squash)
                    LinearKeyframe(Pose.above.squash, duration: 0.18)
                    LinearKeyframe(0.24, duration: 0.05, timingCurve: .easeOut)
                    LinearKeyframe(-0.05, duration: 0.08, timingCurve: .easeInOut)
                    LinearKeyframe(0, duration: 0.12)
                    LinearKeyframe(0.1, duration: 0.04, timingCurve: .easeOut)
                    SpringKeyframe(0, duration: 0.28, spring: .snappy)
                }
                KeyframeTrack(\.height) {
                    MoveKeyframe(Pose.above.height)
                    LinearKeyframe(0, duration: 0.19, timingCurve: .easeIn)
                    LinearKeyframe(0.8, duration: 0.12, timingCurve: .easeOut)
                    LinearKeyframe(0, duration: 0.12, timingCurve: .easeIn)
                }
            }
            .opacity(dotted ? 1 : 0)
            .animation(still ? Motion.reduced : .linear(duration: 0.04), value: dotted)
    }

    private nonisolated func posed(_ dot: some View, _ pose: Pose) -> some View {
        dot
            .scaleEffect(x: 1 + pose.squash, y: 1 - pose.squash, anchor: .bottom)
            .visualEffect { [height = pose.height] view, space in
                view.offset(y: -height * space.size.height)
            }
    }
}

#Preview("Icon art") {
    VStack(spacing: Theme.Space.l) {
        IconArt { Wordmark().padding(.horizontal, 8) }
        HStack { PropCard(prop: .receipt); PropCard(prop: .headphones) }
    }
    .padding()
    .background(SkyBackground())
}
