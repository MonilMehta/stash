import Foundation
import Testing
@testable import Tuck

@MainActor
struct SplashTests {
    @Test func skipEndsTheSplashAndItCannotReopen() {
        let splash = Splash()
        #expect(splash.isShowing)
        splash.skip()
        #expect(splash.phase == .done)
        splash.open(Motion.open)
        #expect(splash.phase == .done)
    }

    @Test func openingAlwaysEndsTheSplash() {
        let splash = Splash()
        splash.open(Motion.open)
        #expect(splash.phase != .gathering)
        // A redirect can arrive while the sky is still opening.
        splash.skip()
        #expect(!splash.isShowing)
    }

    @Test func finishingTheWelcomeOpensHomeInsteadOfEndingTheMoment() {
        let launch = Splash()
        launch.welcomeChanged(showing: false)
        #expect(!launch.isShowing)

        let card = CGRect(x: 40, y: 200, width: 300, height: 300)
        let leaving = Splash(leaving: .init(mark: Splash.mark(on: card), visible: false))
        #expect(leaving.departure?.mark.midX == card.midX && leaving.departure?.mark.midY == card.midY)
        leaving.welcomeChanged(showing: false)
        #expect(leaving.phase == .gathering)
        // Replaying the welcome straight away wins over the wordmark still in flight.
        leaving.welcomeChanged(showing: true)
        #expect(!leaving.isShowing)
    }

    @Test func onlyExternalNavigationRedirects() throws {
        let name = "TuckTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        func router() -> AppRouter { AppRouter(defaults: defaults, arguments: []) }

        #expect(!router().isRedirected)
        let finished = router()
        finished.finishWelcome()
        #expect(!finished.isRedirected)

        let capturing = router(), searching = router(), linked = router()
        capturing.isCapturing = true
        searching.search("keys")
        linked.openLinkedItem(UUID())
        #expect(capturing.isRedirected && searching.isRedirected && linked.isRedirected)
    }
}
