import Foundation
import OSLog
import UserNotifications

nonisolated struct LocalReminderScheduler: ReminderScheduling {
    // UNUserNotificationCenter keeps only a weak reference to its delegate.
    private static let delegate = ReminderNotificationDelegate()

    init() {
        UNUserNotificationCenter.current().delegate = Self.delegate
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            Logger().error("Could not request reminder permission: \(error.localizedDescription, privacy: .private)")
            return false
        }
    }

    func schedule(id: UUID, itemID: UUID, title: String, body: String, date: Date) async {
        guard let components = Self.deliveryComponents(for: date) else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = [ReminderNotificationDelegate.itemKey: itemID.uuidString]
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger)
        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            Logger().error("Could not schedule reminder: \(error.localizedDescription, privacy: .private)")
        }
    }

    // Leave the time zone unset so the alarm follows local time when travelling.
    static func deliveryComponents(for date: Date, now: Date = .now, calendar: Calendar = .current) -> DateComponents? {
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second],
                                                 from: date.tuckDeliveryDate(in: calendar))
        guard let delivery = calendar.date(from: components), delivery > now else { return nil }
        return components
    }

    func cancel(id: UUID) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id.uuidString])
        center.removeDeliveredNotifications(withIdentifiers: [id.uuidString])
    }
}

nonisolated extension Date {
    // Date-only values arrive at local midnight. The timeline and the alert
    // must agree about when one of these reminders becomes overdue.
    func tuckDeliveryDate(in calendar: Calendar) -> Date {
        guard self == calendar.startOfDay(for: self) else { return self }
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: self) ?? self
    }
}

extension ReminderScheduling {
    // A pending request contains the location as it was at creation time.
    // Reusing its ID replaces the old text without adding a second alert.
    @MainActor
    func refreshLocation(for item: Item) {
        let itemID = item.id, body = item.whereabouts
        for reminder in item.reminders where !reminder.isDone && reminder.date.tuckDeliveryDate(in: .current) > .now {
            let id = reminder.id, title = reminder.title, date = reminder.date
            Task { await schedule(id: id, itemID: itemID, title: title, body: body, date: date) }
        }
    }
}

private nonisolated final class ReminderNotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let itemKey = "itemID"

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
              let value = response.notification.request.content.userInfo[Self.itemKey] as? String,
              let id = UUID(uuidString: value) else { return }
        await AppServices.shared.router.openLinkedItem(id)
    }
}
