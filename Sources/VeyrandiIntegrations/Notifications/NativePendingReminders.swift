import UserNotifications
import VeyrandiApplication

enum NativePendingReminders {
    struct Store: Sendable {
        let pending: @Sendable () async -> [UNNotificationRequest]
        let canSchedule: @Sendable () async -> Bool
        let remove: @Sendable ([String]) -> Void
        let add: @Sendable (UNNotificationRequest) async throws -> Void

        static let local = Self(
            pending: { await UNUserNotificationCenter.current().pendingNotificationRequests() },
            canSchedule: {
                let settings = await UNUserNotificationCenter.current().notificationSettings()
                return UserNotificationsPurchaseReminderCenter.permits(settings.authorizationStatus)
            },
            remove: { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: $0) },
            add: { try await UNUserNotificationCenter.current().add($0) })
    }

    static func replace(
        _ planned: [UNNotificationRequest], for owner: NativeNotificationBudget.Center, prefix: String,
        store: Store = .local
    ) async -> Bool {
        let pending = await store.pending()
        let owned = pending.filter { $0.identifier.hasPrefix(prefix) }
        guard await store.canSchedule() else {
            store.remove(owned.map(\.identifier))
            return false
        }
        let upcoming = planned.compactMap { request in
            (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate().map { (request: request, date: $0) }
        }
        let held = NativeNotificationBudget.held(pending.map(\.identifier))
        let desired = NativeNotificationBudget.kept(upcoming, for: owner, pending: held, fireDate: \.date)
        return await reconcile(desired.map(\.request), owned: owned, remove: store.remove, add: store.add)
    }

    static func reconcile(
        _ desired: [UNNotificationRequest], owned: [UNNotificationRequest],
        remove: ([String]) -> Void, add: (UNNotificationRequest) async throws -> Void
    ) async -> Bool {
        let existing = Dictionary(uniqueKeysWithValues: owned.map { ($0.identifier, $0) })
        let desiredIDs = Set(desired.map(\.identifier))
        let obsolete = existing.keys.filter { !desiredIDs.contains($0) }
        if !obsolete.isEmpty { remove(obsolete) }
        do {
            for request in desired where existing[request.identifier] != request {
                try await add(request)
            }
            return true
        } catch {
            NativeFailureLog.record("reminder replacement", error)
            return false
        }
    }
}
