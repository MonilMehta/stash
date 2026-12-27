import SwiftUI

/// One continuous scene. The same keys fit the print, lift off it, then land
/// next to the answer. All distances are in a 340-point square.
struct WelcomeScene: View {
    let position: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var arrived = false

    var body: some View {
        GeometryReader { space in
            let size = space.size
            Storyboard(position: position, lift: arrived || reduceMotion ? 0 : 1)
                .frame(width: 340, height: 340)
                .scaleEffect(min(size.width, size.height) / 340)
                .position(x: size.width / 2, y: size.height / 2)
                .opacity(arrived ? 1 : 0)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) { arrived = true }
        }
    }
}

private struct Storyboard: View, Animatable {
    private static let headphones = UIImage(named: "headphones-sticker.png")
    private static let keys = UIImage(named: "keys-sticker.png")
    private static let tag = UIImage(named: "SmilingTag.png")

    nonisolated var position: CGFloat
    nonisolated var lift: CGFloat

    nonisolated var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(position, lift) }
        set { position = newValue.first; lift = newValue.second }
    }

    // Interpolate the four resting poses. Apply the spring to time, so every
    // part of the scene follows the same path on a drag, a tap or a reversal.
    private func pose(_ welcome: CGFloat, _ snap: CGFloat, _ place: CGFloat, _ find: CGFloat) -> CGFloat {
        if position < 1 { return welcome + (snap - welcome) * position }
        if position < 2 { return snap + (place - snap) * (position - 1) }
        return place + (find - place) * (position - 2)
    }

    var body: some View {
        let slide = max(0, min(1, position))
        let arc = sin(position * .pi)
        let photo = max(0, 1 - abs(position - 1))
        let result = max(0, position - 2)
        let scale = pose(0.79, 0.82, 1, 0.68)
        let angle = pose(16, -6, -19, 9) + arc * 10 - lift * 20
        let x = pose(215, 174, 129, 162)
        let y = pose(127, 171, 153, 176) - abs(arc) * 32 - lift * 54
        let radians = angle * .pi / 180
        // The split ring sits just above the centre of the cutout.
        let ring = CGPoint(x: x - scale * (6 * cos(radians) - 17 * sin(radians)),
                           y: y - scale * (17 * cos(radians) + 6 * sin(radians)))
        let eye = CGPoint(x: pose(221, 284, 163, 156),
                          y: pose(207, 345, 219, 261) - lift * 25 - arc * 26)

        ZStack {
            Pocket(front: false, slide: slide, lift: lift)
            if let image = Self.headphones {
                StickerImage(image: image)
                    .frame(width: 174, height: 188)
                    .rotationEffect(.degrees(-23 - slide * 32 + lift * 19))
                    .position(x: 115 - slide * 340, y: 116 + slide * 52 - lift * 70)
                    .opacity(1 - slide)
            }
            Snapshot()
                .scaleEffect(0.7 + photo * 0.3)
                .rotationEffect(.degrees(pose(17, -6, -28, -28)))
                .position(x: pose(424, 170, -110, -110), y: 169 + 112 * (1 - photo))
                .opacity(photo)
            Answer()
                .rotationEffect(.degrees(8 - result * 12))
                .position(x: 170 + (1 - result) * 270, y: 184)
                .opacity(result)

            if let image = Self.keys {
                StickerImage(image: image)
                    .frame(width: 260, height: 270)
                    .scaleEffect(scale)
                    .rotationEffect(.degrees(angle))
                    .rotation3DEffect(.degrees(arc * 24), axis: (0, 1, 0))
                    .position(x: x, y: y)
            }
            Pocket(front: true, slide: slide, lift: lift)

            if position < 1, let tag = Self.tag {
                Image(uiImage: tag)
                    .resizable().scaledToFit()
                    .frame(width: 102, height: 128)
                    .shadow(color: Theme.shadow.opacity(0.4), radius: 5, y: 6)
                    .rotationEffect(.degrees(18 + slide * 58 - lift * 50), anchor: .init(x: 0.489, y: 0.20))
                    .position(x: eye.x + 1.12, y: eye.y + 38.4)
                    .opacity(1 - slide)
            } else {
                LocationLabel()
                    .rotationEffect(.degrees(pose(0, 53, 13, -9) + 18 * arc), anchor: .init(x: 0.125, y: 0.5))
                    .position(x: eye.x + 63, y: eye.y)
                    .opacity(1 - photo)
            }
            Cord(start: ring, end: eye, bend: 24 + 32 * arc)
                .opacity(1 - photo)
            Query()
                .rotationEffect(.degrees(3 + (1 - result) * 12))
                .position(x: 170 + (1 - result) * 190, y: 54 - (1 - result) * 68)
                .opacity(result)
        }
    }
}

private struct Snapshot: View {
    private static let photo = UIImage(named: "keys.jpg")

    var body: some View {
        if let photo = Self.photo {
            Image(uiImage: photo)
                .resizable()
                .scaledToFill()
                .frame(width: 246, height: 246)
                .clipShape(.rect(cornerRadius: 8))
                .padding(8)
                .background(Theme.paper, in: .rect(cornerRadius: 16))
                .shadow(color: Theme.shadow.opacity(0.24), radius: 9, y: 7)
                .overlay {
                    RoundedRectangle(cornerRadius: 26)
                        .strokeBorder(Theme.cobalt, lineWidth: 4)
                        .mask {
                            Grid(horizontalSpacing: 190, verticalSpacing: 190) {
                                ForEach(0..<2) { _ in
                                    GridRow { Rectangle(); Rectangle() }
                                }
                            }
                        }
                        .padding(-10)
                }
        }
    }
}

private struct Answer: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 28)
            .fill(Theme.surface)
            .overlay {
                RoundedRectangle(cornerRadius: 22)
                    .fill(Theme.sunken)
                    .padding(8)
            }
            .frame(width: 222, height: 220)
            .shadow(color: Theme.shadow.opacity(0.15), radius: 9, y: 6)
    }
}

private struct Query: View {
    var body: some View {
        Label("Where are my keys?", systemImage: "magnifyingglass")
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(Theme.onCobaltFill)
            .padding(.horizontal, 22)
            .frame(height: 54)
            .background(Theme.cobaltFill, in: .capsule)
            .shadow(color: Theme.shadow.opacity(0.22), radius: 6, y: 5)
    }
}
