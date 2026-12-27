import Foundation
import Testing
@testable import Tuck

@MainActor
struct WelcomeTests {
    @Test func finishPersistsAndReplayDoesNotResetIt() throws {
        let name = "TuckTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let first = AppRouter(defaults: defaults, arguments: [])
        #expect(first.isWelcoming)
        first.finishWelcome()
        #expect(!first.isWelcoming)

        let next = AppRouter(defaults: defaults, arguments: [])
        #expect(!next.isWelcoming)
        next.isWelcoming = true
        #expect(!AppRouter(defaults: defaults, arguments: []).isWelcoming)
        #if DEBUG
        #expect(AppRouter(defaults: defaults, arguments: ["-welcome"]).isWelcoming)
        #endif
    }

    @Test func externalNavigationTakesPriorityWithoutMarkingTheTourFinished() throws {
        let name = "TuckTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let router = AppRouter(defaults: defaults, arguments: [])
        let id = UUID()
        router.openLinkedItem(id)
        router.openLinkedItem(id)
        #expect(!router.isWelcoming)
        #expect(router.path == [.item(id)])
        router.path.removeAll()
        #expect(!router.isWelcoming)

        let shortcut = AppRouter(defaults: defaults, arguments: [])
        #expect(shortcut.isWelcoming)
        shortcut.isCapturing = true
        #expect(!shortcut.isWelcoming)
        shortcut.isCapturing = false
        #expect(!shortcut.isWelcoming)
        #if DEBUG
        #expect(!AppRouter(defaults: defaults, arguments: ["-seed"]).isWelcoming)
        #expect(AppRouter(defaults: defaults, arguments: ["-seed", "-welcome"]).isWelcoming)
        #endif
    }
}
