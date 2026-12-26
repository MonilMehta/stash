import SwiftData
import SwiftUI

@main
struct TuckApp: App {
    private let services = AppServices.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(services)
                .environment(services.router)
                .environment(services.store)
                .modelContainer(services.container)
                .tint(Theme.cobalt)
                #if DEBUG
                .task { await SampleLibrary.seedIfRequested(services) }
                #endif
        }
    }
}
