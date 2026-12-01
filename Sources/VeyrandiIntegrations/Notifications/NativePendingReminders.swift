import Foundation
import UserNotifications
import VeyrandiApplication

enum NativePendingReminders {
    static func replace(_ planned: [UNNotificationRequest], for owner: NativeNotificationBudget.Center, prefix: String)
        async -> Bool
    {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let owned = pending.filter { $0.identifier.hasPrefix(prefix) }
        let settings = await center.notificationSettings()
        guard UserNotificationsPurchaseReminderCenter.permits(settings.authorizationStatus) else {
            center.removePendingNotificationRequests(withIdentifiers: owned.map(\.identifier))
            return false
        }
        let upcoming = planned.compactMap { request in
            (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate().map { (request: request, date: $0) }
        }
        let held = NativeNotificationBudget.held(pending.map(\.identifier), dueNamespace: nil)
        let desired = NativeNotificationBudget.kept(upcoming, for: owner, pending: held, fireDate: \.date)
        return await reconcile(desired.map(\.request), owned: owned, remove: center.removePendingNotificationRequests) {
            try await center.add($0)
        }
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
