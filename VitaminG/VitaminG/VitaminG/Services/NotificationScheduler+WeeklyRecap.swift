import Foundation
import UserNotifications
import os

// MARK: - Sunday recap reminder

extension NotificationScheduler {

    /// Separate identifier so the recap coexists with the daily and win reminders.
    static let weeklyRecapIdentifier = "com.kyleharrington.VitaminG.weeklyRecap"

    func makeWeeklyRecapContent() -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Your week in Vitamin G"
        content.body = "See what you were grateful for this week."
        content.sound = .default
        return content
    }

    /// Schedules one repeating local notification for Sunday at 6 PM.
    /// Remove-before-add keeps a single request (iOS 64-request cap). Call only when
    /// notifications are authorized.
    func scheduleWeeklyRecap() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.weeklyRecapIdentifier])

        var components = DateComponents()
        components.weekday = 1   // Sunday in the Gregorian calendar
        components.hour = 18
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: Self.weeklyRecapIdentifier,
            content: makeWeeklyRecapContent(),
            trigger: trigger
        )
        do {
            try await center.add(request)
        } catch {
            VGLog.notifications.error("Failed to add weekly recap request: \(error.localizedDescription, privacy: .public)")
        }
    }
}
