import SwiftData
import SwiftUI

/// Composition root. Concrete types are named here and nowhere else.
@Observable
final class AppServices {
    static let shared = AppServices()

    let container: ModelContainer
    let images = ImageStore.shared
    #if DEBUG && targetEnvironment(simulator)
    let analyzer: any PhotoAnalyzing = SimulatorAnalyzer()
    #else
    let analyzer: any PhotoAnalyzing = OnDeviceAnalyzer()
    #endif
    let search: any ItemSearching = HybridSearch()
    let scheduler: any ReminderScheduling = LocalReminderScheduler()
    let store: ItemStore
    let router = AppRouter()

    private init() {
        do {
            container = try ModelContainer(for: Item.self, Place.self, Move.self, Reminder.self)
        } catch {
            fatalError("Could not open the Stash library: \(error)")
        }
        store = ItemStore(context: container.mainContext, images: images, scheduler: scheduler, indexer: SpotlightIndexer())
    }
}
