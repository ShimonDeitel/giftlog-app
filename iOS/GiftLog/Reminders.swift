import Foundation
import UserNotifications

/// Optional occasion reminders (a Pro feature). Notifications are requested ONLY when a Pro user
/// schedules a reminder, so the core app needs zero permissions.
enum Reminders {

    @discardableResult
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        return granted
    }

    /// Schedule a one-time reminder a few days before a recipient's next occasion.
    /// `identifier` should be stable per reminder so re-scheduling replaces the old one.
    static func scheduleOccasion(identifier: String,
                                 recipientName: String,
                                 occasionName: String,
                                 fireDate: Date) {
        let content = UNMutableNotificationContent()
        content.title = "\(occasionName) coming up"
        content.body = "Time to think of a gift for \(recipientName)."
        content.sound = .default

        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.add(request)
    }

    static func cancel(identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
