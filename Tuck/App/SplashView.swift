import SwiftUI

/// One opening moment, shared by whatever plays it and by the screens it opens onto.
/// The app launches with one, and finishing the welcome makes another.
@Observable
final class Splash {
    enum Phase { case gathering, opening, done }
    /// Where the welcome leaves its wordmark, and whether it was already showing there.
    struct Departure { let mark: CGRect, visible: Bool }

    /// Set when this opens Home from the end of the welcome rather than from a launch.
    let departure: Departure?
    private(set) var phase = Phase.gathering
    /// Where the splash hands over its wordmark on Home, and its sky on the welcome. Global coordinates.
    var headerMark: CGRect?
    var welcomeCard: CGRect?

    var isShowing: Bool { phase != .done }
    /// For artwork that loads underneath. SwiftUI abandons a fade that runs while its screen is
    /// still hidden, and the picture then stays half faded, so let it simply be there.
    var artworkFade: Animation? { isShowing ? nil : Motion.reduced }

    init(leaving departure: Departure? = nil) {
        self.departure = departure
    }

    /// The wordmark's place on the welcome's icon.
    static func mark(on card: CGRect) -> CGRect {
        CGRect(x: card.midX, y: card.midY, width: 0, height: 0)
            .insetBy(dx: -card.width * 0.4805, dy: -card.width * 0.168)
    }

    func open(_ animation: Animation) {
        guard phase == .gathering else { return }
        withAnimation(animation, completionCriteria: .removed) {
            phase = .opening
        } completion: {
            self.phase = .done
        }
    }

    /// The welcome closing is what starts a departure, so it only ends a launch.
    func welcomeChanged(showing: Bool) {
        if showing || departure == nil { skip() }
    }

    /// Something more urgent is on screen, such as a shortcut or a tapped reminder.
    func skip() {
        guard isShowing else { return }
        withAnimation(Motion.reduced) { phase = .done }
    }
}

/// Picks up from the system launch screen, which has the same sky and the same lettering.
/// The icon's things slide in, the dot lands, then the sky opens onto the app.
struct SplashView: View {
    let splash: Splash
    let welcoming: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var gathered = false
    @State private var dotted = false
    @State private var landed = false

    /// The launch screen draws its image at this size, in the middle of the screen.
    private static let mark = CGSize(width: 280, height: 98)

    var body: some View {
        GeometryReader { space in
            let screen = CGRect(origin: .zero, size: space.size)
            let origin = space.frame(in: .global).origin
            let opening = splash.phase == .opening && !reduceMotion
            let card = opening && welcoming ? splash.welcomeCard?.offsetBy(dx: -origin.x, dy: -origin.y) : nil
            let header = opening && !welcoming ? splash.headerMark?.offsetBy(dx: -origin.x, dy: -origin.y) : nil

            ZStack {
                sky(in: card ?? screen, card: card != nil, clear: opening && card == nil)
                mark(in: card.map(Splash.mark(on:))
                     ?? header
                     ?? CGRect(x: screen.midX - Self.mark.width / 2, y: screen.midY - Self.mark.height / 2,
                               width: Self.mark.width, height: Self.mark.height))
                    // Without a place to land, leave with the sky.
                    .opacity(opening && card == nil && header == nil ? 0 : 1)
            }
        }
        .ignoresSafeArea()
        .opacity(reduceMotion && splash.phase == .opening ? 0 : 1)
        .contentShape(.rect)
        .onTapGesture { leave() }
        // The app is ready underneath, so let go as soon as the sky starts to open.
        .allowsHitTesting(splash.phase == .gathering)
        .accessibilityHidden(true)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: landed)
        .task { await play() }
    }

    private func play() async {
        do {
            // Let the first frame match the launch screen before anything moves.
            try await Task.sleep(for: .milliseconds(50))
            gathered = true
            try await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 260))
            dotted = true
            try await Task.sleep(for: .milliseconds(190))
            landed = !reduceMotion
            try await Task.sleep(for: .milliseconds(430))
            leave()
        } catch {}
    }

    private func leave() {
        splash.open(reduceMotion ? Motion.reduced : Motion.open)
    }

    private func mark(in frame: CGRect) -> some View {
        Wordmark(dotted: dotted)
            .frame(width: frame.width, height: frame.height)
            .position(x: frame.midX, y: frame.midY)
    }

    /// Fills the screen, or fits exactly over the welcome's icon.
    private func sky(in frame: CGRect, card: Bool, clear: Bool) -> some View {
        let side = card ? frame.width : frame.width * 1.1
        // The welcome draws its icon at 308 points, then scales the whole scene.
        let scale = card ? side / 308 : 1
        let shape = RoundedRectangle(cornerRadius: card ? side * 0.22 : 0, style: .continuous)
        return ZStack {
            Theme.sky
            cloud(CGRect(x: 0.35, y: 0.115, width: 0.15, height: 0.085), in: frame.size, side: side, clear: clear)
            cloud(CGRect(x: 0.28, y: 0.70, width: 0.25, height: 0.095), in: frame.size, side: side, clear: clear)
            ForEach(Array(IconProp.allCases.enumerated()), id: \.element) { index, prop in
                let out: CGFloat = reduceMotion || (gathered && !clear) ? 0 : 1
                prop.image
                    .resizable()
                    .scaledToFit()
                    .frame(width: prop.frame.width * side, height: prop.frame.height * side)
                    .rotationEffect(.degrees(prop.exit.width * out * 18))
                    .offset(x: prop.exit.width * out * side * 0.5, y: prop.exit.height * out * side * 0.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: prop.corner)
                    .opacity(reduceMotion && !gathered ? 0 : 1)
                    .animation(reduceMotion ? Motion.reduced : Motion.slide.delay(Double(index) * 0.045),
                               value: gathered)
            }
        }
        .frame(width: frame.width, height: frame.height)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Theme.white, lineWidth: 5 * scale).opacity(card ? 1 : 0) }
        .shadow(color: Theme.shadow.opacity(card ? 0.2 : 0), radius: 12 * scale, y: 8 * scale)
        .opacity(clear ? 0 : 1)
        .position(x: frame.midX, y: frame.midY)
    }

    private func cloud(_ frame: CGRect, in size: CGSize, side: CGFloat, clear: Bool) -> some View {
        Image("Sticker/cloud")
            .resizable()
            .scaledToFit()
            .frame(width: frame.width * side, height: frame.height * side)
            .position(x: frame.midX * size.width, y: frame.midY * size.height)
            .offset(x: reduceMotion || gathered ? 0 : -26)
            .opacity(gathered ? 1 : 0)
            .animation(reduceMotion ? Motion.reduced : Motion.drift, value: gathered)
    }
}

/// The end of the welcome: the page clears around its wordmark, which then becomes Home's header.
struct WelcomeDeparture: View {
    let splash: Splash
    let departure: Splash.Departure
    /// Swaps the welcome for Home, unseen, while only the wordmark is showing.
    let swap: () -> Void

    @State private var shown: Bool

    init(splash: Splash, departure: Splash.Departure, swap: @escaping () -> Void) {
        self.splash = splash
        self.departure = departure
        self.swap = swap
        _shown = State(initialValue: departure.visible)
    }

    var body: some View {
        GeometryReader { space in
            let origin = space.frame(in: .global).origin
            let opening = splash.phase == .opening
            let header = opening ? splash.headerMark : nil
            let frame = (header ?? departure.mark).offsetBy(dx: -origin.x, dy: -origin.y)
            Wordmark()
                .frame(width: frame.width, height: frame.height)
                .scaleEffect(shown ? 1 : 0.7)
                .position(x: frame.midX, y: frame.midY)
                // Without a place to land, leave with the welcome.
                .opacity(shown && !(opening && header == nil) ? 1 : 0)
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .allowsHitTesting(splash.phase == .gathering)
        .accessibilityHidden(true)
        .task {
            withAnimation(Motion.snappy) { shown = true }
            // Let the page finish clearing, since loading Home would freeze it half faded.
            try? await Task.sleep(for: .milliseconds(departure.visible ? 260 : 300))
            // Even if something else took the screen, the welcome was finished.
            swap()
            await homeSettles()
            if !Task.isCancelled { splash.open(Motion.open) }
        }
    }

    /// Home stalls the screen while it first loads, which would swallow the flight.
    /// Wait for its header, then for a few beats in a row to come on time.
    private func homeSettles() async {
        let clock = ContinuousClock()
        let limit = clock.now + .seconds(1.5)
        var steady = 0
        while steady < 3, clock.now < limit, !Task.isCancelled {
            let start = clock.now
            try? await Task.sleep(for: .milliseconds(16))
            let onTime = clock.now - start < .milliseconds(34)
            steady = onTime && splash.headerMark != nil ? steady + 1 : 0
        }
    }
}

#Preview("Splash") {
    @Previewable @State var splash = Splash()
    ZStack {
        SkyBackground()
        Button("Again") { splash = Splash() }
        if splash.isShowing {
            SplashView(splash: splash, welcoming: false).id(ObjectIdentifier(splash))
        }
    }
}
