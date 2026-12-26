import SwiftUI

nonisolated enum Route: Hashable {
    case item(UUID)
    case place(UUID)
    case places
    case reminders
}

@Observable
final class AppRouter {
    var path: [Route] = []
    var isCapturing = false
    var isSearching = false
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
