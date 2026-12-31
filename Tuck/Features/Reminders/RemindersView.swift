import SwiftData
import SwiftUI

struct RemindersView: View {
    @Environment(ItemStore.self) private var store
    @Environment(\.calendar) private var calendar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Query(filter: #Predicate<Item> { $0.expiryDate != nil }) private var papers: [Item]
    @Query private var reminders: [Reminder]

    @State private var checkingID: UUID?
    @State private var undoID: UUID?
    @State private var saveFailed = false

    var body: some View {
        TimelineView(.everyMinute) { clock in
            let groups = events(at: clock.date)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Text("Reminders")
                        .font(.display())
                        .foregroundStyle(Theme.accent)
                        .accessibilityAddTraits(.isHeader)
                    if groups.isEmpty {
                        VStack(alignment: .leading, spacing: Theme.Space.s) {
                            PropCard(prop: .receipt)
                                .padding(.bottom, Theme.Space.m)
                            Text("Nothing due").font(.display(.title2))
                            Text("Open an item to add a reminder. Expiry dates also show up here.")
                                .foregroundStyle(Theme.inkSoft)
                        }
                        .padding(.top, Theme.Space.xl)
                    }
                    ForEach(DueRange.allCases, id: \.self) { range in
                        if let entries = groups[range] {
                            Text(range.rawValue)
                                .font(.display(.title3))
                                .foregroundStyle(range == .overdue ? Theme.coral : Theme.accent)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.top, Theme.Space.l)
                                .padding(.bottom, Theme.Space.s)
                            ForEach(entries) { entry in
                                timelineRow(entry, overdue: range == .overdue, now: clock.date)
                                    .transition(.opacity)
                            }
                        }
                    }
                }
                .padding([.horizontal, .top], Theme.Space.m)
                .padding(.bottom, Theme.Space.xl)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if let undoID, let reminder = reminders.first(where: { $0.id == undoID && $0.isDone }) {
                HStack(spacing: Theme.Space.s) {
                    Button { toggle(reminder) } label: {
                        Text(typeSize.isAccessibilitySize ? "Undo" : "Undo completion")
                            .font(.headline)
                            .foregroundStyle(Theme.accent)
                            .frame(minHeight: 44)
                    }
                    .accessibilityLabel("Undo completing \(reminder.title)")
                    Button {
                        withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) { self.undoID = nil }
                    } label: {
                        Image(systemName: "xmark").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Dismiss")
                }
                .buttonStyle(.borderless)
                .padding(.leading, Theme.Space.l)
                .padding(.trailing, Theme.Space.xs)
                .padding(.vertical, Theme.Space.xs)
                .glassEffect(.regular, in: .rect(cornerRadius: Theme.Radius.l))
                .padding(.horizontal, Theme.Space.m)
                .transition(.opacity)
            }
        }
        .task(id: checkingID) {
            // The save happens on tap. Only the row's departure waits for the checkmark.
            guard checkingID != nil else { return }
            do { try await Task.sleep(for: .milliseconds(480)) } catch { return }
            withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) { checkingID = nil }
        }
        .alert("Couldn’t update the reminder", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check the available storage on your iPhone and try again.")
        }
    }

    private func events(at now: Date) -> [DueRange: [DueEvent]] {
        var entries = papers.compactMap { item in
            item.expiryDate.map { DueEvent(item: item, reminder: nil, date: $0) }
        }
        for reminder in reminders where !reminder.isDone || reminder.id == checkingID {
            guard let item = reminder.item else { continue }
            entries.append(DueEvent(item: item, reminder: reminder, date: reminder.date.tuckDeliveryDate(in: calendar)))
        }
        entries.sort { $0.date < $1.date }
        return Dictionary(grouping: entries) { entry -> DueRange in
            let cutoff = entry.reminder == nil ? calendar.startOfDay(for: now) : now
            if entry.date < cutoff { return .overdue }
            if calendar.isDate(entry.date, equalTo: now, toGranularity: .weekOfYear) { return .week }
            if calendar.isDate(entry.date, equalTo: now, toGranularity: .month) { return .month }
            return .later
        }
    }

    private func timelineRow(_ entry: DueEvent, overdue: Bool, now: Date) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Space.s))
            : AnyLayout(HStackLayout(spacing: Theme.Space.m))
        return HStack(spacing: Theme.Space.s) {
            NavigationLink(value: Route.item(entry.item.id)) {
                layout {
                    StickerView(item: entry.item, maxPixel: 220)
                        .frame(width: 60, height: 60)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        Text(entry.reminder?.title ?? entry.item.title)
                            .font(.headline)
                            .strikethrough(entry.reminder?.isDone == true)
                        if let reminder = entry.reminder, reminder.title != entry.item.title {
                            Text(entry.item.title).foregroundStyle(Theme.inkSoft)
                        }
                        Text(entry.when(now: now, calendar: calendar, overdue: overdue))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(overdue ? Theme.coral : Theme.inkSoft)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the item")
            if let reminder = entry.reminder {
                ReminderCheck(reminder: reminder, overdue: overdue) { toggle(reminder) }
            }
        }
        .padding(.vertical, Theme.Space.m)
    }

    private func toggle(_ reminder: Reminder) {
        let done = !reminder.isDone
        do {
            try withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) {
                try store.setDone(reminder, done)
                checkingID = done ? reminder.id : nil
                undoID = checkingID
            }
        } catch {
            saveFailed = true
        }
    }
}

private enum DueRange: String, CaseIterable {
    case overdue = "Overdue", week = "This week", month = "This month", later = "Later"
}

private struct DueEvent: Identifiable {
    let item: Item
    let reminder: Reminder?
    let date: Date

    var id: UUID { reminder?.id ?? item.id }

    func when(now: Date, calendar: Calendar, overdue: Bool) -> String {
        if reminder != nil { return date.reminderLabel(now: now, calendar: calendar) }
        if calendar.isDate(date, inSameDayAs: now) { return "Expires today" }
        return (overdue ? "Expired " : "Expires ") + date.formatted(date: .abbreviated, time: .omitted)
    }
}

struct ItemRemindersSection: View {
    let item: Item
    @Environment(ItemStore.self) private var store
    @Environment(\.calendar) private var calendar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var adding = false
    @State private var saveFailed = false
    @State private var pendingDeletion: Reminder?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("Reminders")
                .font(.display(.title3))
                .accessibilityAddTraits(.isHeader)
            if !item.reminders.isEmpty {
                TimelineView(.everyMinute) { clock in
                    VStack(spacing: Theme.Space.s) {
                        ForEach(item.reminders.sorted(by: { $0.date < $1.date })) { reminder in
                            reminderRow(reminder, at: clock.date)
                        }
                    }
                }
            }
            Button { adding = true } label: {
                Label("Add reminder", systemImage: "plus")
                    .foregroundStyle(Theme.accent)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: 44)
            }
        }
        .buttonStyle(.borderless)
        .sensoryFeedback(.success, trigger: item.reminders.count) { old, new in new > old }
        .sheet(isPresented: $adding) { AddReminderSheet(item: item) }
        .confirmationDialog("Delete this reminder?", isPresented: Binding(
            get: { pendingDeletion != nil },
            set: { if !$0 { pendingDeletion = nil } }
        ), titleVisibility: .visible, presenting: pendingDeletion) { reminder in
            Button("Delete reminder", role: .destructive) {
                update { try store.delete(reminder) }
            }
        }
        .alert("Couldn’t update the reminder", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Check the available storage on your iPhone and try again.")
        }
    }

    private func reminderRow(_ reminder: Reminder, at now: Date) -> some View {
        let delivery = reminder.date.tuckDeliveryDate(in: calendar)
        let overdue = !reminder.isDone && delivery < now
        let label = VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(reminder.title).strikethrough(reminder.isDone)
            Text(delivery.reminderLabel(now: now, calendar: calendar))
                .font(.subheadline)
                .foregroundStyle(overdue ? Theme.coral : Theme.inkSoft)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity, alignment: .leading)

        return VStack(spacing: Theme.Space.xs) {
            if typeSize.isAccessibilitySize { label }
            HStack(spacing: Theme.Space.s) {
                ReminderCheck(reminder: reminder, overdue: overdue) {
                    update { try store.setDone(reminder, !reminder.isDone) }
                }
                if typeSize.isAccessibilitySize { Spacer() } else { label }
                Button(role: .destructive) { pendingDeletion = reminder } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(Theme.coral)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Delete reminder, \(reminder.title)")
            }
        }
    }

    private func update(_ change: () throws -> Void) {
        do {
            try withAnimation(reduceMotion ? Motion.reduced : Motion.snappy) { try change() }
        } catch {
            saveFailed = true
        }
    }
}

private struct ReminderCheck: View {
    let reminder: Reminder
    let overdue: Bool
    let toggle: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: toggle) {
            ZStack {
                Image(systemName: "circle")
                    .foregroundStyle(overdue ? Theme.coral : Theme.accent)
                    .opacity(reminder.isDone ? 0 : 1)
                if reminder.isDone {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.45).combined(with: .opacity))
                }
            }
            .font(.title)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
            .animation(reduceMotion ? Motion.reduced : Motion.settle, value: reminder.isDone)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(reminder.isDone ? "Mark \(reminder.title) as incomplete" : "Complete \(reminder.title)")
        .accessibilityValue(reminder.isDone ? "Completed" : "Incomplete")
        .sensoryFeedback(.success, trigger: reminder.isDone) { _, done in done }
    }
}

private extension Date {
    func reminderLabel(now: Date, calendar: Calendar) -> String {
        if calendar.isDate(self, inSameDayAs: now) {
            return "Today at " + formatted(date: .omitted, time: .shortened)
        }
        return formatted(date: .abbreviated, time: .shortened)
    }
}

private struct AddReminderSheet: View {
    let item: Item
    @Environment(ItemStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var title: String
    @State private var day: Date
    @State private var saving = false
    @State private var notificationsOff = false
    @State private var errorMessage: String?

    init(item: Item) {
        self.item = item
        _title = State(initialValue: item.title)
        let calendar = Calendar.current
        let soonest = Self.firstMorning(in: calendar)
        let advance = item.expiryDate.flatMap { calendar.date(byAdding: .day, value: -7, to: $0) }
        _day = State(initialValue: max(soonest, advance ?? soonest))
    }

    private static func firstMorning(in calendar: Calendar) -> Date {
        calendar.nextDate(after: .now, matching: DateComponents(hour: 9, minute: 0, second: 0),
                          matchingPolicy: .nextTime) ?? .now
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    Text("Add reminder")
                        .font(.display(.title2))
                        .accessibilityAddTraits(.isHeader)
                    TextField("Reminder title", text: $title, axis: .vertical)
                        .padding(Theme.Space.m)
                        .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.s))
                    if let expiry = item.expiryDate {
                        LabeledContent("Expiry date", value: expiry.formatted(date: .abbreviated, time: .omitted))
                            .foregroundStyle(Theme.inkSoft)
                    }
                    let picker = DatePicker("Remind me on", selection: $day,
                                            in: calendar.startOfDay(for: Self.firstMorning(in: calendar))...,
                                            displayedComponents: .date)
                        .tint(Theme.datePickerTint(for: day, in: calendar))
                    if typeSize.isAccessibilitySize {
                        Text("Remind me on").accessibilityHidden(true)
                        picker.labelsHidden()
                    } else {
                        picker
                    }
                    if let delivery = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) {
                        Text("Alerts arrive at \(delivery.formatted(date: .omitted, time: .shortened)) local time.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.inkSoft)
                    }
                    Button("Save reminder") {
                        saving = true
                        Task { await save() }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(title.trimmed.isEmpty)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, Theme.Space.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.canvas)
            .foregroundStyle(Theme.ink)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
            .disabled(saving)
        }
        .interactiveDismissDisabled(saving)
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .alert("Reminder saved", isPresented: $notificationsOff) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                dismiss()
            }
            Button("Done", role: .cancel) { dismiss() }
        } message: {
            Text("You’ll see this reminder in Stash. Turn on notifications in Settings for alerts on new reminders.")
        }
        .alert("Couldn’t save the reminder", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func save() async {
        guard let date = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day), date > .now else {
            saving = false
            day = Self.firstMorning(in: calendar)
            errorMessage = "That time has passed. Choose a future day."
            return
        }
        do {
            if try await store.addReminder(to: item, title: title.trimmed, date: date) {
                dismiss()
            } else {
                notificationsOff = true
            }
        } catch {
            saving = false
            errorMessage = "Check the available storage on your iPhone and try again."
        }
    }
}
