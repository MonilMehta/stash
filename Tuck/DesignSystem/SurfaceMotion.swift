import SwiftUI

extension View {
    /// Staggered entrance for list and grid children.
    func arrive(index: Int) -> some View {
        modifier(Arrival(index: index))
    }

    /// Rises into place as the splash opens, and never again after that.
    func emerge(index: Int, from distance: CGFloat = 34) -> some View {
        modifier(Emergence(index: index, distance: distance))
    }

    /// One-shot glint across a surface each time the trigger changes.
    func glint(trigger: some Equatable) -> some View {
        modifier(Glint(trigger: trigger))
    }
}

private struct Arrival: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    func body(content: Content) -> some View {
        let atRest = reduceMotion || visible
        content
            .scaleEffect(atRest ? 1 : 0.965)
            .offset(y: atRest ? 0 : 9)
            .opacity(visible ? 1 : 0)
            .onAppear {
                guard !visible else { return }
                let delay = Double(min(max(index, 0), 5)) * 0.036
                withAnimation(reduceMotion ? Motion.reduced : Motion.snappy.delay(delay)) {
                    visible = true
                }
            }
    }
}

private struct Emergence: ViewModifier {
    let index: Int
    let distance: CGFloat
    @Environment(Splash.self) private var splash: Splash?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let waiting = splash?.phase == .gathering && !reduceMotion
        let delay = 0.05 + Double(min(max(index, 0), 7)) * 0.04
        content
            .scaleEffect(waiting ? 0.9 : 1)
            .offset(y: waiting ? distance : 0)
            .opacity(waiting ? 0 : 1)
            .animation(Motion.settle.delay(delay), value: waiting)
    }
}

private struct Glint<Trigger: Equatable>: ViewModifier {
    let trigger: Trigger
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var passes: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .modifier(GlintPass(passes: passes, reduced: reduceMotion))
            .onChange(of: trigger) {
                // Retarget a continuous value, even when tapped again mid-pass.
                withAnimation(reduceMotion ? Motion.reduced : .easeOut(duration: 0.54)) {
                    passes += 1
                }
            }
    }
}

private struct GlintPass: ViewModifier, Animatable {
    nonisolated var passes: CGFloat
    let reduced: Bool

    nonisolated var animatableData: CGFloat {
        get { passes }
        set { passes = newValue }
    }

    func body(content: Content) -> some View {
        let phase = passes.truncatingRemainder(dividingBy: 1)
        content
            .colorEffect(
                ShaderLibrary.default.tuckReflection(
                    .boundingRect, .float(phase * 2 - 0.5), .float(0.44), .color(Theme.white)
                ),
                isEnabled: !reduced && phase > 0
            )
            .opacity(reduced ? 1 - 0.15 * sin(Double(phase) * .pi) : 1)
    }
}

#Preview("Arrival and glint") {
    @Previewable @State var generation = 0
    @Previewable @State var highlight = 0
    VStack(spacing: Theme.Space.m) {
        ForEach(0..<4) { index in
            Text(["Car keys", "Passport", "Headphones", "Charger"][index])
                .font(.display(.title2))
                .foregroundStyle(Theme.accent)
                .glint(trigger: highlight)
                .arrive(index: index)
        }
        .id(generation)
        Button("Show again") { generation += 1 }
        Button("Catch the light") { highlight += 1 }
    }
    .buttonStyle(PrimaryButtonStyle())
    .padding()
    .background(Theme.canvas)
}
