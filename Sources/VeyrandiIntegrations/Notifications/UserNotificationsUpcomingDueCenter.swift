public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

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
        let requests = await center.pendingNotificationRequests()
        let existing = Dictionary(uniqueKeysWithValues: requests.filter {
            NativeUpcomingDueNotificationCodec.owns($0.identifier, namespace: namespace)
        }.map { ($0.identifier, $0) })
        try Task.checkCancellation()
        let authorization = try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                reply(NativeDailyLoggingNotificationCodec.authorization(settings))
            }
        }
        guard authorization.permitsScheduling else {
            center.removePendingNotificationRequests(withIdentifiers: Array(existing.keys))
            fired.forgetUndelivered()
            return
        }
        fired.setPermitted(at: now)
        let language = NativeUpcomingDueNotificationCodec.language(locale)
        // The record keeps only times that have come. A payment that left the list leaves it.
        var times = recorded
        let planned = NativeUpcomingDueNotificationCodec.schedule(
            reminders, fired: recorded, timeZone: timeZone, now: now)
        let pending = NativeNotificationBudget.held(requests.map(\.identifier), dueNamespace: namespace)
        let kept = NativeNotificationBudget.kept(planned, for: .upcomingDue, pending: pending) { $0.fire.date }
        let limit = NativeNotificationBudget.allowance(for: .upcomingDue, pending: pending)
        let desired = Set(kept.map { NativeUpcomingDueNotificationCodec.identifier($0.reminder, namespace: namespace) })
        var obsolete = existing.keys.filter { !desired.contains($0) }.sorted()
        var count = existing.count
        for (reminder, fire) in kept {
            try Task.checkCancellation()
            let id = NativeUpcomingDueNotificationCodec.identifier(reminder, namespace: namespace)
            let next = request(id, reminder: reminder, fire: fire, locale: locale, language: language)
            // Same-ID replacement keeps its slot. At capacity, move only one slot at a time and restore it if needed.
            let isNew = existing[id] == nil
            let displaced = isNew && count >= limit ? obsolete.popLast().flatMap { existing[$0] } : nil
            try await Self.install(next, displacing: displaced)
            if isNew && displaced == nil { count += 1 }
            times[reminder.id] = fire.date
            fired.replace(times)
        }
        try Task.checkCancellation()
        center.removePendingNotificationRequests(withIdentifiers: obsolete)
        let listed = Set(reminders.map(\.id))
        let pendingIDs = Set(kept.map { $0.reminder.id })
        fired.replace(times.filter { pendingIDs.contains($0.key) || (listed.contains($0.key) && $0.value <= now) })
    }

    private static func install(_ request: UNNotificationRequest, displacing old: UNNotificationRequest?) async throws {
        try await install(request, displacing: old) { request in
            try await UNUserNotificationCenter.current().add(request)
        } remove: { id in
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
        }
    }

    static func install(
        _ request: UNNotificationRequest, displacing old: UNNotificationRequest?,
        add: (UNNotificationRequest) async throws -> Void, remove: (String) -> Void
    ) async throws {
        if let old { remove(old.identifier) }
        do {
            try await add(request)
        } catch {
            if let old { try? await add(old) }
            throw error
        }
    }

    private func request(
        _ id: String, reminder: SystemSurfaceDueReminder, fire: NativeUpcomingDueNotificationCodec.Fire,
        locale: Locale, language: AppLanguage
    ) -> UNNotificationRequest {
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
        return UNNotificationRequest(
            identifier: id, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: fire.components, repeats: false))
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
