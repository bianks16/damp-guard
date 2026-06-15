import SwiftUI
import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var authorized: Bool = false

    private let center = UNUserNotificationCenter.current()
    private let prefix = "dampguard.reminder."

    private init() { refreshStatus() }

    // MARK: - Authorization

    func refreshStatus() {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    // MARK: - Repeating reminders

    private func identifiers(for reminder: ReminderItem) -> [String] {
        if reminder.weekdays.isEmpty { return ["\(prefix)\(reminder.id.uuidString)"] }
        return reminder.weekdays.map { "\(prefix)\(reminder.id.uuidString).\($0)" }
    }

    func schedule(_ reminder: ReminderItem) {
        cancel(reminder)
        guard reminder.enabled else { return }

        let content = UNMutableNotificationContent()
        content.title = reminder.kind.title
        content.body = reminder.kind.body
        content.sound = .default

        func request(weekday: Int?) -> UNNotificationRequest {
            var comps = DateComponents()
            comps.hour = reminder.hour
            comps.minute = reminder.minute
            if let weekday = weekday { comps.weekday = weekday }
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let id = weekday == nil
                ? "\(prefix)\(reminder.id.uuidString)"
                : "\(prefix)\(reminder.id.uuidString).\(weekday!)"
            return UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        }

        if reminder.weekdays.isEmpty {
            center.add(request(weekday: nil))
        } else {
            for wd in reminder.weekdays { center.add(request(weekday: wd)) }
        }
    }

    func cancel(_ reminder: ReminderItem) {
        // Remove every possible identifier (any weekday) so toggling repeat modes never leaks.
        var ids = ["\(prefix)\(reminder.id.uuidString)"]
        ids += (1...7).map { "\(prefix)\(reminder.id.uuidString).\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// Re-sync the full set: cancel everything we own, then schedule the enabled ones.
    func syncAll(_ reminders: [ReminderItem], masterEnabled: Bool) {
        center.getPendingNotificationRequests { requests in
            let ours = requests.map { $0.identifier }.filter { $0.hasPrefix(self.prefix) }
            self.center.removePendingNotificationRequests(withIdentifiers: ours)
            guard masterEnabled else { return }
            for r in reminders where r.enabled { self.schedule(r) }
        }
    }

    // MARK: - One-off (mould recheck)

    func scheduleMouldRecheck(spotID: UUID, roomName: String, at date: Date) {
        cancelMouldRecheck(spotID: spotID)
        guard date > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = ReminderKind.recheckMould.title
        content.body = "\(roomName): \(ReminderKind.recheckMould.body)"
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let req = UNNotificationRequest(identifier: "\(prefix)mould.\(spotID.uuidString)",
                                        content: content, trigger: trigger)
        center.add(req)
    }

    func cancelMouldRecheck(spotID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: ["\(prefix)mould.\(spotID.uuidString)"])
    }
}
