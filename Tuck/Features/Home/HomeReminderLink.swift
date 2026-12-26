import SwiftData
import SwiftUI

struct HomeReminderLink: View {
    @Environment(\.calendar) private var calendar

    var body: some View {
        TimelineView(.everyMinute) { clock in
            HomeDueLine(now: clock.date, calendar: calendar)
        }
    }
}

private struct HomeDueLine: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query private var due: [Reminder]
    @Query private var expiring: [Item]
    let now: Date
    let calendar: Calendar
    let tomorrow: Date

    init(now: Date, calendar: Calendar) {
        self.now = now
        self.calendar = calendar
        let today = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        self.tomorrow = tomorrow
        var reminders = FetchDescriptor<Reminder>(
            predicate: #Predicate { !$0.isDone },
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
        if let reminder = due.first, reminder.date < tomorrow || reminder.date < (expiring.first?.expiryDate ?? .distantFuture) {
            let delivery = reminder.date.tuckDeliveryDate(in: calendar)
            let overdue = delivery < now
            let title = reminder.title.trimmed.isEmpty ? reminder.item?.title ?? "Reminder" : reminder.title
            let timing = delivery < tomorrow ? "Due today" : "Due \(delivery.formatted(.dateTime.month().day()))"
            link(title, status: overdue ? "Overdue" : timing, overdue: overdue)
        } else if let item = expiring.first, let date = item.expiryDate {
            link(item.title, status: date < tomorrow ? "Expires today" : "Expires \(date.formatted(.dateTime.month().day()))")
        } else {
            OtherReminderLink {
                link(nil, status: "Reminders")
            }
        }
    }

    private func link(_ title: String?, status: String, overdue: Bool = false) -> some View {
        Button {
            router.open(.reminders)
        } label: {
            HStack(spacing: Theme.Space.s) {
                let timing = Text(status)
                    .fontWeight(.semibold)
                    .foregroundStyle(overdue ? Theme.coral : Theme.cobalt)
                if let title {
                    Text("\(timing) · \(title)")
                        .foregroundStyle(Theme.ink)
                } else {
                    timing
                }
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
        .accessibilityLabel(title.map { "\($0), \(status)" } ?? status)
        .accessibilityHint("Opens reminders")
    }
}

/// Keep the timeline reachable even with only completed reminders or dates
/// outside the next month. Only check for these when there's no due line.
private struct OtherReminderLink<Content: View>: View {
    @Query private var reminders: [Reminder]
    @Query private var papers: [Item]
    let content: () -> Content

    init(content: @escaping () -> Content) {
        self.content = content
        var reminders = FetchDescriptor<Reminder>()
        reminders.fetchLimit = 1
        _reminders = Query(reminders)
        var papers = FetchDescriptor<Item>(predicate: #Predicate { $0.expiryDate != nil })
        papers.fetchLimit = 1
        _papers = Query(papers)
    }

    var body: some View {
        if !reminders.isEmpty || !papers.isEmpty { content() }
    }
}
