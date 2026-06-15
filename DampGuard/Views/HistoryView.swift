import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: AppStore
    @State private var confirmClear = false

    private var grouped: [(day: Date, events: [HistoryEvent])] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: store.history) { cal.startOfDay(for: $0.date) }
        return dict.keys.sorted(by: >).map { (day: $0, events: dict[$0]!.sorted { $0.date > $1.date }) }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    if store.history.isEmpty {
                        EmptyStateView(icon: "clock.arrow.circlepath", title: "No activity yet",
                                       message: "Readings, dew-point flags, mould logs and fixes will appear here.")
                    } else {
                        ForEach(grouped, id: \.day) { group in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(dayLabel(group.day)).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                ForEach(group.events) { event in eventRow(event) }
                            }
                        }
                    }
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Activity", displayMode: .large)
        .navigationBarItems(trailing: Button(action: { confirmClear = true }) { Image(systemName: "trash") }
                                .foregroundColor(Theme.textSecondary).disabled(store.history.isEmpty))
        .alert(isPresented: $confirmClear) {
            Alert(title: Text("Clear activity?"),
                  message: Text("This removes the activity feed. Your rooms and readings stay."),
                  primaryButton: .destructive(Text("Clear")) { store.clearHistory() },
                  secondaryButton: .cancel())
        }
    }

    private func eventRow(_ event: HistoryEvent) -> some View {
        Card(padding: Theme.Space.s + 2) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(event.kind.color.opacity(0.16)).frame(width: 38, height: 38)
                    Image(systemName: event.kind.icon).foregroundColor(event.kind.color).font(.system(size: 16, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.text).font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        if let room = event.roomName {
                            Text(room).font(Theme.caption(11)).foregroundColor(Theme.cyan)
                            Text("·").foregroundColor(Theme.textMuted)
                        }
                        Text(Formatters.time(event.date)).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                    }
                }
                Spacer()
            }
        }
    }

    private func dayLabel(_ day: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return "Today" }
        if cal.isDateInYesterday(day) { return "Yesterday" }
        return Formatters.date(day)
    }
}
