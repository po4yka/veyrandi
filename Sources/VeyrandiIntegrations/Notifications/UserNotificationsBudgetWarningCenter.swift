public import Foundation
import UserNotifications
public import VeyrandiApplication

public protocol NativeBudgetWarningCenter: Sendable {
    func send(_ warnings: [SystemSurfaceBudgetWarning], spaceID: UUID, activeIDs: Set<String>, locale: Locale)
        async throws
}

public actor UserNotificationsBudgetWarningCenter: NativeBudgetWarningCenter {
    private let namespace: UUID?
    private let defaults: UserDefaults
    private let system: any NativeNotificationSystem

    public init(isolatedTestNamespace: UUID? = nil, defaults: UserDefaults = .standard) {
        namespace = isolatedTestNamespace
        self.defaults = defaults
        system = UserNotificationsSystem()
    }

    init(namespace: UUID?, defaults: UserDefaults, system: any NativeNotificationSystem) {
        self.namespace = namespace
        self.defaults = defaults
        self.system = system
    }

    public func send(
        _ warnings: [SystemSurfaceBudgetWarning], spaceID: UUID, activeIDs: Set<String>, locale: Locale
    ) async throws {
        try await NativeNotificationGate.shared.run {
            try await self.sendNow(warnings, spaceID: spaceID, activeIDs: activeIDs, locale: locale)
        }
    }

    private func sendNow(
        _ warnings: [SystemSurfaceBudgetWarning], spaceID: UUID, activeIDs: Set<String>, locale: Locale
    ) async throws {
        try Task.checkCancellation()
        let sent = NativeSentBudgetWarnings(namespace: namespace, spaceID: spaceID, defaults: defaults)
        sent.retain(activeIDs)
        let new = warnings.filter { activeIDs.contains($0.id) && !sent.contains($0.id) }
        guard !new.isEmpty else { return }
        guard try await system.authorization().permitsScheduling else { return }
        let pending = Set(try await system.pendingIdentifiers())
        let warningCount = pending.filter { $0.hasPrefix(NativeBudgetWarningNotificationCodec.base) }.count
        let open = min(
            NativeNotificationBudget.systemLimit - pending.count,
            NativeNotificationBudget.Center.budgetWarning.share - warningCount)
        var available = max(0, open)
        for warning in new {
            let identifier = NativeBudgetWarningNotificationCodec.identifier(warning, namespace: namespace)
            if pending.contains(identifier) {
                sent.insert(warning.id)
                continue
            }
            guard available > 0 else { continue }
            let content = UNMutableNotificationContent()
            content.title = NativeBudgetWarningNotificationCodec.title(.generic, locale: locale)
            content.body = NativeBudgetWarningNotificationCodec.body(.generic, locale: locale)
            content.sound = .default
            content.userInfo[NativeFinancialNotificationPrivacy.detailKey] = false
            if let link = warning.link { content.userInfo["link"] = link.url.absoluteString }
            let request = UNNotificationRequest(
                identifier: identifier,
                content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false))
            try Task.checkCancellation()
            try await system.add(request)
            sent.insert(warning.id)
            available -= 1
        }
    }
}

public enum NativeFinancialNotificationPrivacy {
    static let detailKey = "veyrandi.disclosesFinancialDetails"

    public static func revoke(namespace: UUID?) async throws {
        try await NativeNotificationGate.shared.run {
            let center = UNUserNotificationCenter.current()
            let pending = try await NativeNotificationRead.value { reply in
                UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                    reply(requests.filter { requiresRemoval($0, namespace: namespace) }.map(\.identifier))
                }
            }
            center.removePendingNotificationRequests(withIdentifiers: pending)
            let delivered = try await NativeNotificationRead.value { reply in
                UNUserNotificationCenter.current().getDeliveredNotifications { notifications in
                    reply(
                        notifications.map(\.request).filter { requiresRemoval($0, namespace: namespace) }.map(
                            \.identifier))
                }
            }
            center.removeDeliveredNotifications(withIdentifiers: delivered)
        }
    }

    static func requiresRemoval(_ request: UNNotificationRequest, namespace: UUID?) -> Bool {
        let owned =
            NativeUpcomingDueNotificationCodec.owns(request.identifier, namespace: namespace)
            || NativeBudgetWarningNotificationCodec.owns(request.identifier, namespace: namespace)
        return owned && request.content.userInfo[detailKey] as? Bool != false
    }
}
