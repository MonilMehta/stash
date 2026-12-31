import SwiftUI

nonisolated enum Route: Hashable {
    case item(UUID)
    case place(UUID)
    case places
    case reminders
}

@Observable
final class AppRouter {
    private let defaults: UserDefaults
    private static let welcomeKey = "didFinishWelcome"
    var isWelcoming: Bool

    init(defaults: UserDefaults = .standard, arguments: [String] = ProcessInfo.processInfo.arguments) {
        self.defaults = defaults
        isWelcoming = !defaults.bool(forKey: Self.welcomeKey)
        #if DEBUG
        if arguments.contains("-seed") { isWelcoming = false }
        if arguments.contains("-welcome") { isWelcoming = true }
        #endif
    }

    func finishWelcome() {
        defaults.set(true, forKey: Self.welcomeKey)
        isWelcoming = false
    }

    // External navigation wins, including a cold launch from Spotlight or a
    // shortcut. Only an explicit Skip or Finish completes the tour for good.
    var path: [Route] = [] {
        didSet { if !path.isEmpty { isWelcoming = false } }
    }
    var isCapturing = false {
        didSet { if isCapturing { isWelcoming = false } }
    }
    var isSearching = false {
        didSet { if isSearching { isWelcoming = false } }
    }
    /// Something other than Home or the welcome is asking for the screen.
    var isRedirected: Bool { isCapturing || isSearching || !path.isEmpty }
    /// Prefills search, e.g. from Siri or a suggestion chip.
    var pendingQuery: String?
    /// Set right after saving so Home can play the "tucked in" arrival, then clears it.
    var justAdded: UUID?
    /// The cover's binding changes before its exit transition has finished.
    var captureDismissed = true

    func open(_ route: Route) {
        isCapturing = false
        path.append(route)
    }

    func search(_ query: String? = nil) {
        isCapturing = false
        pendingQuery = query
        isSearching = true
    }
}
