import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager
    @AppStorage(DefaultsKey.notificationsEnabled) private var notificationsEnabled = true

    @State private var editing: ReminderItem?
    @State private var showAdd = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    masterCard
                    if store.data.reminders.isEmpty {
                        EmptyStateView(icon: "bell.slash", title: "No reminders",
                                       message: "Add reminders to ventilate, measure humidity in the evening or check a cold corner after a cold snap.",
                                       actionTitle: "Add Reminder") { showAdd = true }
                    } else {
                        ForEach(store.data.reminders) { reminder in
                            Button(action: { editing = reminder }) { reminderRow(reminder) }
                                .buttonStyle(PressableStyle())
                        }
                        ActionButton(title: "Add Reminder", systemImage: "plus", kind: .secondary) { showAdd = true }
                    }
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Reminders", displayMode: .large)
        .sheet(isPresented: $showAdd) { ReminderEditorSheet(existing: nil).environmentObject(store).environmentObject(notifications) }
        .sheet(item: $editing) { r in ReminderEditorSheet(existing: r).environmentObject(store).environmentObject(notifications) }
        .onAppear { notifications.refreshStatus() }
    }

    private var masterCard: some View {
        Card(tint: notificationsEnabled ? Theme.cyan.opacity(0.4) : nil) {
            VStack(alignment: .leading, spacing: 10) {
                Toggle(isOn: $notificationsEnabled) {
                    HStack(spacing: 8) {
                        Image(systemName: "bell.fill").foregroundColor(Theme.cyan)
                        Text("Allow reminders").font(Theme.semibold(16)).foregroundColor(Theme.textPrimary)
                    }
                }.toggleStyle(SwitchToggleStyle(tint: Theme.cyan))
                .onChange(of: notificationsEnabled) { on in
                    if on {
                        notifications.requestAuthorization { _ in store.resyncNotifications() }
                    } else {
                        store.resyncNotifications()
                    }
                }
                Text(notificationsEnabled
                     ? (notifications.authorized ? "Scheduled reminders are active." : "Enable notifications in iOS Settings to receive these.")
                     : "Reminders are paused — nothing will be delivered.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
        }
    }

    private func reminderRow(_ reminder: ReminderItem) -> some View {
        Card {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Theme.cyan.opacity(0.16)).frame(width: 40, height: 40)
                    Image(systemName: reminder.kind.icon).foregroundColor(Theme.cyan)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(reminder.kind.title).font(Theme.semibold(15)).foregroundColor(Theme.textPrimary)
                    Text("\(reminder.timeLabel) · \(reminder.repeatLabel)").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { reminder.enabled },
                    set: { var r = reminder; r.enabled = $0; store.updateReminder(r) }
                ))
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Theme.ok))
            }
        }
    }
}

// MARK: - Editor

private struct ReminderEditorSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let existing: ReminderItem?

    @State private var kind: ReminderKind = .ventilate
    @State private var time = Date()
    @State private var weekdays: Set<Int> = []
    @State private var enabled = true
    @State private var didInit = false

    private var isEditing: Bool { existing != nil }
    private let dayNames = [(1, "S"), (2, "M"), (3, "T"), (4, "W"), (5, "T"), (6, "F"), (7, "S")]

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        if !isEditing {
                            Card {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionHeader(title: "Reminder type", systemImage: "bell.badge")
                                    ForEach(ReminderKind.allCases) { k in
                                        Button(action: { kind = k; time = timeFor(k) }) {
                                            HStack(spacing: 12) {
                                                Image(systemName: k.icon).foregroundColor(kind == k ? .white : Theme.cyan).frame(width: 26)
                                                VStack(alignment: .leading, spacing: 1) {
                                                    Text(k.title).font(Theme.semibold(14)).foregroundColor(kind == k ? .white : Theme.textPrimary)
                                                    Text(k.body).font(Theme.caption(11)).foregroundColor(kind == k ? Color.white.opacity(0.9) : Theme.textMuted)
                                                        .fixedSize(horizontal: false, vertical: true)
                                                }
                                                Spacer()
                                            }
                                            .padding(10)
                                            .background(
                                                Group {
                                                    if kind == k {
                                                        RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.cyanGradient)
                                                    } else {
                                                        RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt)
                                                    }
                                                })
                                        }
                                        .buttonStyle(PressableStyle())
                                    }
                                }
                            }
                        } else {
                            Card {
                                HStack(spacing: 10) {
                                    Image(systemName: kind.icon).foregroundColor(Theme.cyan).font(.system(size: 22))
                                    Text(kind.title).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                                }
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Time", systemImage: "clock.fill")
                                DatePicker("", selection: $time, displayedComponents: .hourAndMinute)
                                    .datePickerStyle(WheelDatePickerStyle())
                                    .labelsHidden()
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Repeat", subtitle: weekdays.isEmpty ? "Every day" : "Selected days", systemImage: "repeat")
                                HStack(spacing: 6) {
                                    ForEach(dayNames, id: \.0) { day in
                                        let on = weekdays.contains(day.0)
                                        Button(action: {
                                            if on { weekdays.remove(day.0) } else { weekdays.insert(day.0) }
                                        }) {
                                            Text(day.1).font(Theme.semibold(14))
                                                .foregroundColor(on ? .white : Theme.textSecondary)
                                                .frame(width: 38, height: 38)
                                                .background(Circle().fill(on ? Theme.cyan : Theme.surfaceAlt))
                                        }
                                        .buttonStyle(PressableStyle())
                                    }
                                }
                                Text("No days selected = every day.").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                            }
                        }
                        Toggle(isOn: $enabled) { Text("Enabled").font(Theme.medium(15)).foregroundColor(Theme.textPrimary) }
                            .toggleStyle(SwitchToggleStyle(tint: Theme.ok))
                            .padding(.horizontal, 4)

                        ActionButton(title: isEditing ? "Save" : "Add Reminder", systemImage: "checkmark.circle.fill", kind: .cyan) { save() }
                        if isEditing {
                            ActionButton(title: "Delete", systemImage: "trash", kind: .danger) {
                                if let e = existing { store.deleteReminder(e) }
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle(isEditing ? "Edit Reminder" : "New Reminder", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !didInit else { return }; didInit = true
            if let e = existing {
                kind = e.kind; weekdays = e.weekdays; enabled = e.enabled
                time = timeFrom(hour: e.hour, minute: e.minute)
            } else {
                time = timeFor(kind)
            }
        }
    }

    private func timeFor(_ k: ReminderKind) -> Date { timeFrom(hour: k.defaultHour, minute: 0) }
    private func timeFrom(hour: Int, minute: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
    }

    private func save() {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
        var reminder = existing ?? ReminderItem(kind: kind, hour: comps.hour ?? 8, minute: comps.minute ?? 0)
        reminder.kind = kind
        reminder.hour = comps.hour ?? 8
        reminder.minute = comps.minute ?? 0
        reminder.weekdays = weekdays
        reminder.enabled = enabled
        if isEditing { store.updateReminder(reminder) } else { store.addReminder(reminder) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
