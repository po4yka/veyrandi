import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeBudgetWarningNotificationCodec {
    static let base = "dev.po4yka.veyrandi.budget-warning."

    static func title(_ disclosure: SystemSurfaceBudgetWarning.Disclosure, locale: Locale) -> String {
        let text = NativeNotificationText(locale: locale)
        switch disclosure {
        case .generic: return text("Budget")
        case .shown(let envelope, _): return text("\(envelope) envelope")
        }
    }

    static func body(_ disclosure: SystemSurfaceBudgetWarning.Disclosure, locale: Locale) -> String {
        let text = NativeNotificationText(locale: locale)
        switch disclosure {
        case .generic: return text("An envelope is over its limit.")
        case .shown(_, let over):
            let amount = NativeUpcomingDueNotificationCodec.money(.init(over), locale: locale)
            return text("Over by \(amount) in this period.")
        }
    }

    static func identifier(_ warning: SystemSurfaceBudgetWarning, namespace: UUID?) -> String {
        prefix(namespace: namespace) + warning.id
    }

    static func owns(_ identifier: String, namespace: UUID?) -> Bool {
        let prefix = prefix(namespace: namespace)
        guard identifier.hasPrefix(prefix) else { return false }
        return namespace != nil || identifier.dropFirst(prefix.count).hasPrefix("warn.")
    }

    private static func prefix(namespace: UUID?) -> String {
        namespace.map { base + $0.uuidString + "." } ?? base
    }
}
