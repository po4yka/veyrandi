public import Foundation
import UserNotifications
public import VeyrandiApplication

/// Sends budget warnings at once, each one only once: the center remembers the identifiers that it sent. A later
/// period has a new identifier, so the same envelope can warn again in the next period.
public protocol NativeBudgetWarningCenter: Sendable {
    func send(_ warnings: [SystemSurfaceBudgetWarning], locale: Locale) async throws
}

/// Real local OS delivery of budget warnings. An accepted request is not delivery evidence.
public actor UserNotificationsBudgetWarningCenter: NativeBudgetWarningCenter {
    private let center = UNUserNotificationCenter.current()
    private let namespace: UUID?
    private let defaults: UserDefaults
    private var key: String {
        "dev.po4yka.veyrandi.budget-warning.sent" + (namespace.map { "." + $0.uuidString } ?? "")
    }

    public init(isolatedTestNamespace: UUID? = nil, defaults: UserDefaults = .standard) {
        namespace = isolatedTestNamespace
        self.defaults = defaults
    }

    public func send(_ warnings: [SystemSurfaceBudgetWarning], locale: Locale) async throws {
        var sent = Set(defaults.stringArray(forKey: key) ?? [])
        let new = warnings.filter { !sent.contains($0.id) }
        guard !new.isEmpty else { return }
        let authorization = try await NativeNotificationRead.value { reply in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                reply(NativeDailyLoggingNotificationCodec.authorization(settings))
            }
        }
        guard authorization.permitsScheduling else { return }
        for warning in new {
            let content = UNMutableNotificationContent()
            content.title = NativeBudgetWarningNotificationCodec.title(warning.disclosure, locale: locale)
            content.body = NativeBudgetWarningNotificationCodec.body(warning.disclosure, locale: locale)
            content.sound = .default
            if let link = warning.link { content.userInfo = ["link": link.url.absoluteString] }
            let request = UNNotificationRequest(
                identifier: NativeBudgetWarningNotificationCodec.identifier(warning, namespace: namespace),
                content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false))
            try Task.checkCancellation()
            try await center.add(request)
            sent.insert(warning.id)
            defaults.set(Array(sent).sorted(), forKey: key)
        }
    }
}
