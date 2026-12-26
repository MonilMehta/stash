import SwiftUI

/// Butter luggage tag. Only ever used for locations.
struct PlaceTag: View {
    let text: String
    var symbol: String = "mappin"
    var swing: Double = -6

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false
    @State private var angle = 0.0

    var body: some View {
        let rotation = reduceMotion ? 0 : settled ? angle : swing
        ViewThatFits(in: .horizontal) {
            if !symbol.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: symbol)
                        .imageScale(.small)
                        .accessibilityHidden(true)
                    Text(text)
                }
                .fixedSize()
            }
            Text(text)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.onButter)
        .contentTransition(.opacity)
        .animation(Motion.reduced, value: text)
        .padding(.leading, 22)
        .padding(.trailing, 12)
        .padding(.vertical, 7)
        .background {
            PlaceTagShape()
                .fill(Theme.butter, style: FillStyle(eoFill: true))
                .shadow(color: Theme.shadow.opacity(0.14), radius: 1, y: 1)
        }
        .visualEffect { tag, geometry in
            let pivot = PlaceTagShape.holeX / max(geometry.size.width, 1)
            return tag.rotationEffect(.degrees(rotation), anchor: UnitPoint(x: pivot, y: 0.5))
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(text))
        .onAppear {
            guard !reduceMotion else { settled = true; return }
            withAnimation(Motion.settle) { settled = true }
        }
        .onChange(of: text) {
            guard !reduceMotion else { return }
            withAnimation(Motion.press) { angle = -3.5 } completion: {
                withAnimation(Motion.settle) { angle = 0 }
            }
        }
    }
}

private nonisolated struct PlaceTagShape: Shape {
    static let holeX: CGFloat = 11
    var layoutDirectionBehavior: LayoutDirectionBehavior { .mirrors }

    func path(in rect: CGRect) -> Path {
        let cut = min(10, rect.height * 0.3)
        let left = rect.minX, right = rect.maxX, top = rect.minY, bottom = rect.maxY
        let points = [
            CGPoint(x: left, y: top + cut), CGPoint(x: left + cut, y: top),
            CGPoint(x: right, y: top), CGPoint(x: right, y: bottom),
            CGPoint(x: left + cut, y: bottom), CGPoint(x: left, y: bottom - cut)
        ]
        var path = Path()
        path.move(to: CGPoint(x: left, y: rect.midY))
        for (index, point) in points.enumerated() {
            path.addArc(tangent1End: point, tangent2End: points[(index + 1) % points.count],
                        radius: point.x == right ? 7 : 4)
        }
        path.closeSubpath()
        path.addEllipse(in: CGRect(x: left + Self.holeX - 3, y: rect.midY - 3, width: 6, height: 6))
        return path
    }
}

/// Main call to action. Keep the label legible even if it wraps.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = isEnabled && configuration.isPressed
        let foreground = isEnabled ? Theme.onCobaltFill : Theme.inkSoft
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(foreground)
            .tint(foreground)
            .padding(.horizontal, Theme.Space.l)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                RoundedRectangle(cornerRadius: 28)
                    .fill(isEnabled ? Theme.cobaltFill : Theme.sunken)
                    .overlay {
                        RoundedRectangle(cornerRadius: 28)
                            .fill(Theme.shadow.opacity(pressed ? 0.16 : 0))
                    }
                    .shadow(color: Theme.cobaltFill.opacity(isEnabled && !pressed ? 0.18 : 0), radius: 5, y: 3)
            }
            .contentShape(.rect(cornerRadius: 28))
            .scaleEffect(pressed && !reduceMotion ? 0.975 : 1)
            .animation(reduceMotion ? Motion.reduced : (pressed ? Motion.press : Motion.snappy), value: pressed)
    }
}

/// For tappable cards, chips and stickers.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.95
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = isEnabled && configuration.isPressed
        configuration.label
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
            .opacity(isEnabled ? (pressed ? 0.78 : 1) : 0.45)
            .scaleEffect(pressed && !reduceMotion ? scale : 1)
            .animation(reduceMotion ? Motion.reduced : (pressed ? Motion.press : Motion.snappy), value: pressed)
    }
}

#Preview("Place tag and pressable style") {
    @Previewable @State var moved = false
    VStack(spacing: Theme.Space.l) {
        Button {
            moved.toggle()
        } label: {
            PlaceTag(text: moved ? "Desk drawer" : "Hallway", symbol: moved ? "desktopcomputer" : "door.left.hand.closed")
        }
        .buttonStyle(PressableStyle())
        PlaceTag(text: "Bedroom wardrobe · Second shelf on the left")
            .dynamicTypeSize(.accessibility2)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Theme.canvas)
}

#Preview("Primary button") {
    VStack {
        Button("Tuck it away") {}
        Button("Move it") {}.disabled(true)
        Button("Tuck it away") {}.dynamicTypeSize(.accessibility5)
    }
    .buttonStyle(PrimaryButtonStyle())
    .padding()
    .background(Theme.canvas)
}
