import SwiftUI

struct EmptyCollection: View {
    let zoom: Namespace.ID
    let capture: () -> Void

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            EmptyDrawer()
                .frame(maxWidth: 300)
                .accessibilityHidden(true)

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

private struct EmptyDrawer: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        ZStack {
            Canvas { context, size in
                context.scaleBy(x: size.width / 300, y: size.height / 235)
                drawDrawer(in: &context)
            }
            .shadow(color: Theme.cobalt.opacity(0.13), radius: 12, y: 9)

            Canvas { context, size in
                context.scaleBy(x: size.width / 300, y: size.height / 235)
                context.translateBy(x: 131, y: 63)
                context.rotate(by: .degrees(-34))
                drawKey(in: &context)
            }
            .shadow(color: Theme.cobaltFill.opacity(0.24), radius: 6, y: 6)
            .rotationEffect(.degrees(settled || reduceMotion ? 0 : -16), anchor: .top)
            .offset(y: settled || reduceMotion ? 0 : -24)
            .opacity(settled ? 1 : 0)
        }
        .aspectRatio(300.0 / 235, contentMode: .fit)
        .onAppear {
            withAnimation(reduceMotion ? Motion.reduced : Motion.settle) { settled = true }
        }
    }

    private func drawDrawer(in context: inout GraphicsContext) {
        let body = Path { path in
            path.move(to: CGPoint(x: 33, y: 148))
            path.addLine(to: CGPoint(x: 73, y: 94))
            path.addQuadCurve(to: CGPoint(x: 88, y: 86), control: CGPoint(x: 78, y: 86))
            path.addLine(to: CGPoint(x: 258, y: 86))
            path.addQuadCurve(to: CGPoint(x: 270, y: 98), control: CGPoint(x: 270, y: 86))
            path.addLine(to: CGPoint(x: 270, y: 140))
            path.addQuadCurve(to: CGPoint(x: 267, y: 149), control: CGPoint(x: 270, y: 145))
            path.addLine(to: CGPoint(x: 223, y: 208))
            path.addQuadCurve(to: CGPoint(x: 211, y: 214), control: CGPoint(x: 219, y: 214))
            path.addLine(to: CGPoint(x: 42, y: 214))
            path.addQuadCurve(to: CGPoint(x: 30, y: 202), control: CGPoint(x: 30, y: 214))
            path.addLine(to: CGPoint(x: 30, y: 158))
            path.addQuadCurve(to: CGPoint(x: 33, y: 148), control: CGPoint(x: 30, y: 152))
            path.closeSubpath()
        }
        context.fill(body, with: .color(Theme.surface))
        var faces = context
        faces.clip(to: body)
        let side = Path { path in
            path.addLines([CGPoint(x: 270, y: 90), CGPoint(x: 226, y: 152),
                           CGPoint(x: 226, y: 218), CGPoint(x: 274, y: 218)])
            path.closeSubpath()
        }
        faces.fill(side, with: .color(Theme.sunken))
        faces.stroke(side, with: .color(Theme.cobalt), lineWidth: 2)
        faces.stroke(Path(CGRect(x: 25, y: 152, width: 201, height: 68)), with: .color(Theme.cobalt), lineWidth: 2)
        context.stroke(body, with: .color(Theme.cobalt), lineWidth: 2.5)

        let opening = Path(roundedRect: CGRect(x: 0, y: 0, width: 167, height: 46), cornerRadius: 7)
            .applying(CGAffineTransform(a: 1, b: 0, c: -0.75, d: 1, tx: 84, ty: 96))
        context.fill(opening, with: .color(Theme.cobaltFill.opacity(0.24)))
        var inside = context
        inside.clip(to: opening)
        let back = Path { path in
            path.addLines([CGPoint(x: 84, y: 96), CGPoint(x: 251, y: 96),
                           CGPoint(x: 230, y: 124), CGPoint(x: 84, y: 124)])
            path.closeSubpath()
        }
        inside.fill(back, with: .color(Theme.cobaltFill.opacity(0.4)))
        context.stroke(opening, with: .color(Theme.cobalt), lineWidth: 2)

        let pull = Path(roundedRect: CGRect(x: 87, y: 174, width: 82, height: 15), cornerRadius: 7.5)
        context.fill(pull.offsetBy(dx: 0, dy: 4), with: .color(Theme.cobalt.opacity(0.18)))
        context.fill(pull, with: .color(Theme.cobalt))
        for x in [CGFloat(93), 159] {
            context.fill(Path(ellipseIn: CGRect(x: x, y: 179.5, width: 4, height: 4)), with: .color(Theme.surface))
        }
    }

    private func drawKey(in context: inout GraphicsContext) {
        let head = Path(ellipseIn: CGRect(x: -27, y: -27, width: 54, height: 54))
        let blade = Path { path in
            path.addLines([CGPoint(x: -10, y: 10), CGPoint(x: 10, y: 10),
                           CGPoint(x: 10, y: 40), CGPoint(x: 4, y: 46), CGPoint(x: 10, y: 52),
                           CGPoint(x: 10, y: 59), CGPoint(x: 3, y: 66), CGPoint(x: 10, y: 73),
                           CGPoint(x: 10, y: 81), CGPoint(x: 0, y: 92), CGPoint(x: -10, y: 82)])
            path.closeSubpath()
        }
        let key = head.union(blade)
        let ring = Path(ellipseIn: CGRect(x: -22, y: -55, width: 44, height: 44))
        context.stroke(ring, with: .color(Theme.surface), lineWidth: 13)
        context.stroke(ring, with: .color(Theme.cobalt), lineWidth: 4)
        context.stroke(key, with: .color(Theme.surface), style: StrokeStyle(lineWidth: 11, lineJoin: .round))
        context.fill(key, with: .color(Theme.cobalt))
        context.fill(Path(ellipseIn: CGRect(x: -6, y: -17, width: 12, height: 12)), with: .color(Theme.surface))
        // Bring the near side of the ring through the hole in the key.
        let loop = Path { path in
            path.move(to: CGPoint(x: 22, y: -33))
            path.addCurve(to: CGPoint(x: 0, y: -11), control1: CGPoint(x: 22, y: -21),
                          control2: CGPoint(x: 12, y: -11))
        }
        context.stroke(loop, with: .color(Theme.surface), lineWidth: 10)
        context.stroke(loop, with: .color(Theme.cobalt), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        let groove = Path(roundedRect: CGRect(x: -5, y: 31, width: 3, height: 48), cornerRadius: 1.5)
        context.fill(groove, with: .color(Theme.surface.opacity(0.74)))
    }
}
