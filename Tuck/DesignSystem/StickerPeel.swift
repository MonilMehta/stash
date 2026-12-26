import SwiftUI
import UIKit.UIGestureRecognizerSubclass

extension View {
    /// Press or drag to tip a sticker under the light. Apply before any outer frame.
    func peelable() -> some View {
        modifier(StickerPeel())
    }
}

private struct StickerPeel: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @State private var size = CGSize.zero
    @State private var tilt = CGSize.zero
    @State private var lift: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .modifier(PeelSurface(tilt: tilt, lift: lift, reduced: reduceMotion))
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .gesture(PeelContact { phase, location in
                guard isEnabled else { return }
                switch phase {
                case .began:
                    withAnimation(reduceMotion ? Motion.reduced : Motion.press) {
                        tilt = direction(at: location)
                        lift = 1
                    }
                case .changed:
                    guard !reduceMotion else { return }
                    // No easing during tracking. SwiftUI records the slope of each
                    // animated component so the release spring inherits its velocity.
                    var transaction = Transaction()
                    transaction.isContinuous = true
                    transaction.tracksVelocity = true
                    withTransaction(transaction) { tilt = direction(at: location) }
                default:
                    settle()
                }
            })
            .onChange(of: isEnabled) { if !isEnabled { settle() } }
            .onDisappear { settle() }
    }

    private func direction(at point: CGPoint) -> CGSize {
        let x = 2 * point.x / max(size.width, 1) - 1
        let y = 2 * point.y / max(size.height, 1) - 1
        return CGSize(width: min(1, max(-1, x)), height: min(1, max(-1, y)))
    }

    private func settle() {
        withAnimation(reduceMotion ? Motion.reduced : Motion.settle) {
            lift = 0
            tilt = .zero
        }
    }
}

private struct PeelSurface: ViewModifier, Animatable {
    nonisolated var tilt: CGSize
    nonisolated var lift: CGFloat
    let reduced: Bool

    nonisolated var animatableData: AnimatablePair<CGSize.AnimatableData, CGFloat> {
        get { AnimatablePair(tilt.animatableData, lift) }
        set { tilt.animatableData = newValue.first; lift = newValue.second }
    }

    func body(content: Content) -> some View {
        let x = reduced ? 0 : tilt.width
        let y = reduced ? 0 : tilt.height
        let height = reduced ? 0 : lift
        let light = 0.44 + 0.52 * x + 0.18 * y

        content
            .colorEffect(
                ShaderLibrary.default.tuckReflection(
                    .boundingRect, .float(light), .float(height * 0.32), .color(Theme.white)
                ),
                isEnabled: height > 0
            )
            .rotation3DEffect(.degrees(4 * height - 11 * y), axis: (1, 0, 0), perspective: 0.55)
            .rotation3DEffect(.degrees(10 * x - 2 * height), axis: (0, 1, 0), perspective: 0.55)
            .scaleEffect(1 + 0.025 * height)
            .offset(y: -2 * height)
            .opacity(reduced ? 1 - lift * 0.15 : 1)
    }
}

/// This observer can lose to a scroll view, but can never make a pan or tap fail.
private struct PeelContact: UIGestureRecognizerRepresentable {
    final class Observer: UILongPressGestureRecognizer {
        override func canPrevent(_ preventedGestureRecognizer: UIGestureRecognizer) -> Bool { false }
    }

    let update: (UIGestureRecognizer.State, CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> Observer {
        let observer = Observer()
        observer.minimumPressDuration = 0
        observer.allowableMovement = .greatestFiniteMagnitude
        observer.cancelsTouchesInView = false
        observer.delaysTouchesBegan = false
        observer.delaysTouchesEnded = false
        return observer
    }

    func handleUIGestureRecognizerAction(_ recognizer: Observer, context: Context) {
        update(recognizer.state, context.converter.localLocation)
    }
}
