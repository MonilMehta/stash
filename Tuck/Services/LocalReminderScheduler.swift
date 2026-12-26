import Foundation
nonisolated struct LocalReminderScheduler: ReminderScheduling {
    func requestAuthorization() async -> Bool { false }
    func schedule(id: UUID, itemID: UUID, title: String, body: String, date: Date) async {}
    func cancel(id: UUID) async {}
}
