public import Foundation
import UserNotifications
public import VeyrandiApplication

/// Schedules the upcoming-due, renewal, and monthly review reminders. It is separate from the daily logging center:
/// it owns only the requests with
/// its own prefix, and the daily logging readback ignores them.
public protocol NativeUpcomingDueCenter: Sendable {
    /// Replaces every owned request with `reminders`. Without notification permission it removes them all.
    func replaceUpcomingDue(
        _ reminders: [SystemSurfaceDueReminder], locale: Locale, timeZone: TimeZone, now: Date
    ) async throws
    func removeUpcomingDue() async throws
}

/// Real local OS scheduling of upcoming-due reminders. An accepted pending request is not delivery evidence.
public actor UserNotificationsUpcomingDueCenter: NativeUpcomingDueCenter {
    private let center = UNUserNotificationCenter.current()
    private let namespace: UUID?

    public init(isolatedTestNamespace: UUID? = nil) {
        namespace = isolatedTestNamespace
    }

    public func replaceUpcomingDue(
        _ reminders: [SystemSurfaceDueReminder], locale: Locale, timeZone: TimeZone, now: Date
    ) async throws {
        try await removeUpcomingDue()
        let authorization = try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                reply(NativeDailyLoggingNotificationCodec.authorization(settings))
            }
        }
        guard authorization.permitsScheduling else { return }
        let language = NativeUpcomingDueNotificationCodec.language(locale)
        let planned = reminders.compactMap {
            reminder -> (reminder: SystemSurfaceDueReminder, trigger: UNCalendarNotificationTrigger)? in
            guard let components = NativeUpcomingDueNotificationCodec.fireDate(reminder, timeZone: timeZone, now: now)
            else { return nil }
            return (reminder, UNCalendarNotificationTrigger(dateMatching: components, repeats: false))
        }
        let kept = NativeNotificationBudget.kept(planned, for: .upcomingDue) {
            $0.trigger.nextTriggerDate() ?? .distantFuture
        }
        for (reminder, trigger) in kept {
            let content = UNMutableNotificationContent()
            content.title = NativeUpcomingDueNotificationCodec.title(
                reminder.disclosure, language: language, leadDays: reminder.leadDays)
            content.body = NativeUpcomingDueNotificationCodec.body(
                reminder.disclosure, locale: locale, leadDays: reminder.leadDays)
            content.sound = .default
            if let link = reminder.link { content.userInfo = ["link": link.url.absoluteString] }
            let request = UNNotificationRequest(
                identifier: NativeUpcomingDueNotificationCodec.identifier(reminder, namespace: namespace),
                content: content, trigger: trigger)
            try Task.checkCancellation()
            try await center.add(request)
        }
    }

    public func removeUpcomingDue() async throws {
        let namespace = self.namespace
        let owned = try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                reply(
                    requests.map(\.identifier).filter {
                        NativeUpcomingDueNotificationCodec.owns($0, namespace: namespace)
                    })
            }
        }
        try Task.checkCancellation()
        center.removePendingNotificationRequests(withIdentifiers: owned)
    }
}
