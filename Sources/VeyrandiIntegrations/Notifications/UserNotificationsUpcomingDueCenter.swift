public import Foundation
import UserNotifications
public import VeyrandiApplication
import VeyrandiCore

public protocol NativeUpcomingDueCenter: Sendable {
    func replaceUpcomingDue(
        _ reminders: [SystemSurfaceDueReminder], locale: Locale, timeZone: TimeZone, now: Date
    ) async throws
    func removeUpcomingDue(now: Date) async throws
}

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
        let recorded = fired.times
        let requests = await center.pendingNotificationRequests()
        let existing = Dictionary(
            uniqueKeysWithValues: requests.filter {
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
            if let old {
                do {
                    try await add(old)
                } catch let restoreError {
                    NativeFailureLog.record("upcoming due reminder restore", restoreError)
                }
            }
            throw error
        }
    }

    private func request(
        _ id: String, reminder: SystemSurfaceDueReminder, fire: NativeUpcomingDueNotificationCodec.Fire,
        locale: Locale, language: AppLanguage
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        let disclosure: SystemSurfaceDueReminder.Disclosure =
            reminder.disclosure == .monthlyReview
            ? .monthlyReview : .generic
        content.title = NativeUpcomingDueNotificationCodec.title(
            disclosure, language: language, leadDays: fire.leadDays)
        content.body = NativeUpcomingDueNotificationCodec.body(
            disclosure, locale: locale, leadDays: fire.leadDays)
        content.sound = .default
        content.userInfo[NativeFinancialNotificationPrivacy.detailKey] = false
        if let link = reminder.link { content.userInfo["link"] = link.url.absoluteString }
        return UNNotificationRequest(
            identifier: id, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: fire.components, repeats: false))
    }

    public func removeUpcomingDue(now: Date) async throws {
        try await NativeNotificationGate.shared.run { try await self.removeOwned(now: now) }
    }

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
