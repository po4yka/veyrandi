public import Foundation
import UserNotifications
public import VeyrandiApplication

public protocol NativeBudgetWarningCenter: Sendable {
    func send(_ warnings: [SystemSurfaceBudgetWarning], locale: Locale) async throws
}

public actor UserNotificationsBudgetWarningCenter: NativeBudgetWarningCenter {
    private let namespace: UUID?
    private let sent: NativeSentBudgetWarnings
    private let system: any NativeNotificationSystem

    public init(isolatedTestNamespace: UUID? = nil, defaults: UserDefaults = .standard) {
        namespace = isolatedTestNamespace
        sent = NativeSentBudgetWarnings(namespace: isolatedTestNamespace, defaults: defaults)
        system = UserNotificationsSystem()
    }

    init(namespace: UUID?, defaults: UserDefaults, system: any NativeNotificationSystem) {
        self.namespace = namespace
        sent = NativeSentBudgetWarnings(namespace: namespace, defaults: defaults)
        self.system = system
    }

    public func send(_ warnings: [SystemSurfaceBudgetWarning], locale: Locale) async throws {
        let new = warnings.filter { !sent.contains($0.id) }
        guard !new.isEmpty else { return }
        guard try await system.authorization().permitsScheduling else { return }
        for warning in new.prefix(NativeNotificationBudget.Center.budgetWarning.share) {
            let content = UNMutableNotificationContent()
            content.title = NativeBudgetWarningNotificationCodec.title(.generic, locale: locale)
            content.body = NativeBudgetWarningNotificationCodec.body(.generic, locale: locale)
            content.sound = .default
            content.userInfo[NativeFinancialNotificationPrivacy.detailKey] = false
            if let link = warning.link { content.userInfo["link"] = link.url.absoluteString }
            let request = UNNotificationRequest(
                identifier: NativeBudgetWarningNotificationCodec.identifier(warning, namespace: namespace),
                content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false))
            try Task.checkCancellation()
            try await system.add(request)
            sent.insert(warning.id)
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
