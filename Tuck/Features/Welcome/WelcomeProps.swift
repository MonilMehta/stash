import SwiftUI

struct Pocket: View {
    let front: Bool
    let slide: CGFloat
    let lift: CGFloat

    var body: some View {
        let blue = Theme.cobaltFill
        Group {
            if front {
                PocketFace()
                    .fill(.linearGradient(
                        colors: [blue.mix(with: Theme.white, by: 0.26), blue, blue.mix(with: Theme.shadow, by: 0.3)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .overlay {
                        PocketFace().stroke(Theme.white.opacity(0.25), lineWidth: 1.5)
                        PocketFace()
                            .stroke(Theme.white.opacity(0.68),
                                    style: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [5, 5]))
                            .padding(10)
                    }
                    .shadow(color: Theme.shadow.opacity(0.24), radius: 6, y: -2)
            } else {
                RoundedRectangle(cornerRadius: Theme.Radius.l)
                    .fill(blue.mix(with: Theme.shadow, by: 0.65))
                    .shadow(color: Theme.shadow.opacity(0.24), radius: 12, y: 12)
            }
        }
        .frame(width: 260, height: front ? 158 : 180)
        .rotationEffect(.degrees(-5 - slide * 15 + lift * 7))
        .position(x: 170 - slide * 196, y: (front ? 226 : 215) + slide * 224 + lift * 38)
        .opacity(1 - slide)
    }
}

private nonisolated struct PocketFace: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let lip = min(h * 0.2, 28)
        var path = Path()
        path.move(to: .init(x: 0, y: lip))
        path.addQuadCurve(to: .init(x: 18, y: 6), control: .zero)
        path.addQuadCurve(to: .init(x: w - 18, y: 6), control: .init(x: w / 2, y: 64))
        path.addQuadCurve(to: .init(x: w, y: lip), control: .init(x: w, y: 0))
        path.addArc(tangent1End: .init(x: w, y: h), tangent2End: .init(x: 0, y: h), radius: 32)
        path.addArc(tangent1End: .init(x: 0, y: h), tangent2End: .zero, radius: 32)
        path.closeSubpath()
        return path
    }
}

struct LocationLabel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Hallway").font(.system(size: 22, weight: .bold))
            Text("Top drawer").font(.system(size: 17))
        }
        .foregroundStyle(Theme.onButter)
        .padding(.leading, 42)
        .frame(width: 168, height: 76, alignment: .leading)
        .background {
            PlaceTagShape()
                .fill(.linearGradient(colors: [Theme.butter.mix(with: Theme.white, by: 0.3), Theme.butter],
                                      startPoint: .top, endPoint: .bottom), style: FillStyle(eoFill: true))
                .frame(width: 88, height: 38)
                .scaleEffect(x: 168.0 / 88, y: 2)
                .shadow(color: Theme.onButter.opacity(0.4), radius: 0.6, y: 1.5)
                .shadow(color: Theme.shadow.opacity(0.24), radius: 5, y: 6)
        }
    }
}

struct Cord: View {
    let start: CGPoint
    let end: CGPoint
    let bend: CGFloat

    var body: some View {
        let string = Path { path in
            path.move(to: start)
            path.addCurve(to: end, control1: CGPoint(x: start.x + bend, y: start.y + 5),
                          control2: CGPoint(x: end.x - bend, y: end.y - 15))
            path.addCurve(to: start, control1: CGPoint(x: end.x - bend - 20, y: end.y - 8),
                          control2: CGPoint(x: start.x + bend - 15, y: start.y + 4))
        }
        ZStack {
            string.stroke(Theme.shadow.opacity(0.36), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
            string.stroke(Theme.paper, style: StrokeStyle(lineWidth: 3.4, lineCap: .round, lineJoin: .round))
        }
        .shadow(color: Theme.shadow.opacity(0.4), radius: 1.5, y: 2)
    }
}
