import SwiftUI

extension View {
    /// Scrub from 0 (flat) to 1 (tucked into the anchor in this view's bounds).
    /// The caller controls timing, so a gesture can take over mid-animation.
    func tuckAway(progress: CGFloat, to anchor: UnitPoint) -> some View {
        modifier(TuckAwayEffect(progress: progress, anchor: anchor))
            // Observe the caller's commitment, not repeated crossings as the spring settles.
            .sensoryFeedback(.impact(weight: .light), trigger: progress >= 1) { _, tucked in tucked }
    }
}

private struct TuckAwayEffect: ViewModifier, Animatable {
    nonisolated var progress: CGFloat
    let anchor: UnitPoint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    nonisolated var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let amount = min(max(progress, 0), 1)
        let warping = !reduceMotion && amount > 0 && amount < 1
        let destination = anchor

        content
            .visualEffect { effect, geometry in
                effect.distortionEffect(
                    ShaderLibrary.default.tuckAway(
                        .boundingRect, .float(amount), .float2(destination.x, destination.y)
                    ),
                    maxSampleOffset: warping ? geometry.size : .zero,
                    isEnabled: warping
                )
            }
            // Soften the last few pixels as they disappear into the slot.
            .opacity(reduceMotion ? 1 - amount : min(1, (1 - amount) * 12))
            .allowsHitTesting(amount < 1)
            .accessibilityHidden(amount == 1)
    }
}

#Preview("Stash animation") {
    @Previewable @State var progress: CGFloat = 0
    @Previewable @State var anchor = UnitPoint.bottom
    @Previewable @Environment(\.accessibilityReduceMotion) var reduceMotion

    VStack(spacing: Theme.Space.l) {
        VStack(spacing: Theme.Space.m) {
            Text("Car keys")
                .font(.display())
                .foregroundStyle(Theme.ink)
            PlaceTag(text: "Hallway drawer")
        }
        .padding(Theme.Space.xl)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.m))
        .tuckAway(progress: progress, to: anchor)
        .frame(maxHeight: .infinity)

        Picker("Move toward", selection: $anchor) {
            Text("Bottom").tag(UnitPoint.bottom)
            Text("Corner").tag(UnitPoint.bottomTrailing)
            Text("Left").tag(UnitPoint.leading)
            Text("Center").tag(UnitPoint.center)
        }
        Slider(value: $progress, in: 0...1) { Text("Progress") }
        Button(progress == 1 ? "Bring it back" : "Stash it") {
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) {
                progress = progress == 1 ? 0 : 1
            }
        }
        .buttonStyle(PrimaryButtonStyle())
    }
    .padding(Theme.Space.l)
    .background(Theme.canvas)
    .tint(Theme.accent)
}
