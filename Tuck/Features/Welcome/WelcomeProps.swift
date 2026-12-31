import SwiftUI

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
