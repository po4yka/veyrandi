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
    private let fired: NativeFiredDueReminders

    public init(isolatedTestNamespace: UUID? = nil, defaults: UserDefaults = .standard) {
        namespace = isolatedTestNamespace
        fired = NativeFiredDueReminders(namespace: isolatedTestNamespace, defaults: defaults)
    }

    public func replaceUpcomingDue(
        _ reminders: [SystemSurfaceDueReminder], locale: Locale, timeZone: TimeZone, now: Date
    ) async throws {
        try await NativeNotificationGate.shared.run {
            try await self.replaceNow(reminders, locale: locale, timeZone: timeZone, now: now)
        }
    }

    private func replaceNow(
        _ reminders: [SystemSurfaceDueReminder], locale: Locale, timeZone: TimeZone, now: Date
    ) async throws {
        // Before the removal the record also holds the times of the pending requests. A late reminder keeps its
        // time, so a new publication does not move it later.
        let recorded = fired.times
        try await removeOwned(now: now)
        let authorization = try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                reply(NativeDailyLoggingNotificationCodec.authorization(settings))
            }
        }
        guard authorization.permitsScheduling else {
            fired.forgetUndelivered()
            return
        }
        fired.setPermitted(at: now)
        let language = NativeUpcomingDueNotificationCodec.language(locale)
        // The record keeps only times that have come. A payment that left the list leaves it.
        let listed = Set(reminders.map(\.id))
        var times = recorded.filter { listed.contains($0.key) && $0.value <= now }
        let planned = NativeUpcomingDueNotificationCodec.schedule(
            reminders, fired: recorded, timeZone: timeZone, now: now)
        let pending = await NativeNotificationBudget.pending(dueNamespace: namespace)
        let kept = NativeNotificationBudget.kept(planned, for: .upcomingDue, pending: pending) { $0.fire.date }
        for (reminder, fire) in kept {
            let content = UNMutableNotificationContent()
            content.title = NativeUpcomingDueNotificationCodec.title(
                reminder.disclosure, language: language, leadDays: fire.leadDays)
            content.body = NativeUpcomingDueNotificationCodec.body(
                reminder.disclosure, locale: locale, leadDays: fire.leadDays)
            content.sound = .default
            switch reminder.disclosure {
            case .shown, .hidden: content.userInfo[NativeFinancialNotificationPrivacy.detailKey] = true
            case .generic, .monthlyReview: content.userInfo[NativeFinancialNotificationPrivacy.detailKey] = false
            }
            if let link = reminder.link { content.userInfo["link"] = link.url.absoluteString }
            let request = UNNotificationRequest(
                identifier: NativeUpcomingDueNotificationCodec.identifier(reminder, namespace: namespace),
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: fire.components, repeats: false))
            try Task.checkCancellation()
            try await center.add(request)
            times[reminder.id] = fire.date
            fired.replace(times)
        }
        fired.replace(times)
    }

    /// The removal waits for a running replacement, so that replacement cannot add requests after it.
    public func removeUpcomingDue() async throws {
        try await NativeNotificationGate.shared.run { try await self.removeOwned(now: Date()) }
    }

    /// Removes the pending requests. A removed request never fires, so its time leaves the record with it.
    private func removeOwned(now: Date) async throws {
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
        fired.replace(fired.times.filter { $0.value <= now })
    }
}
