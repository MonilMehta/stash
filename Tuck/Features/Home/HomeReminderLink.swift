import SwiftData
import SwiftUI

struct HomeReminderLink: View {
    @Environment(\.calendar) private var calendar
    @State private var now = Date.now

    var body: some View {
        HomeDueLine(today: calendar.startOfDay(for: now), calendar: calendar)
            .onAppear { now = .now }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                now = .now
            }
    }
}

private struct HomeDueLine: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var due: [Reminder]
    @Query private var expiring: [Item]
    let today: Date
    let tomorrow: Date

    init(today: Date, calendar: Calendar) {
        self.today = today
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        self.tomorrow = tomorrow
        var reminders = FetchDescriptor<Reminder>(
            predicate: #Predicate { !$0.isDone && $0.date < tomorrow },
            sortBy: [SortDescriptor(\.date)]
        )
        reminders.fetchLimit = 1
        _due = Query(reminders)

        // Use an exclusive end so an expiry late on day 30 still counts.
        let end = calendar.date(byAdding: .day, value: 31, to: today) ?? tomorrow
        var items = FetchDescriptor<Item>(
            predicate: #Predicate { ($0.expiryDate ?? end) >= today && ($0.expiryDate ?? end) < end },
            sortBy: [SortDescriptor(\.expiryDate)]
        )
        items.fetchLimit = 1
        _expiring = Query(items)
    }

    var body: some View {
        if let reminder = due.first {
            let overdue = reminder.date < today
            let title = reminder.title.trimmed.isEmpty ? reminder.item?.title ?? "Reminder" : reminder.title
            link(title, status: overdue ? "Overdue" : "Due today", overdue: overdue)
        } else if let item = expiring.first, let date = item.expiryDate {
            link(item.title, status: date < tomorrow ? "Expires today" : "Expires \(date.formatted(.dateTime.month().day()))")
        }
    }

    private func link(_ title: String, status: String, overdue: Bool = false) -> some View {
        Button {
            router.open(.reminders)
        } label: {
            HStack(spacing: Theme.Space.s) {
                let timing = Text(status)
                    .fontWeight(.semibold)
                    .foregroundStyle(overdue ? Theme.coral : Theme.cobalt)
                Text("\(timing) · \(title)")
                    .foregroundStyle(Theme.ink)
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.inkSoft)
                    .accessibilityHidden(true)
            }
            .font(.subheadline)
            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityLabel("\(title), \(status)")
        .accessibilityHint("Opens reminders")
    }
}
