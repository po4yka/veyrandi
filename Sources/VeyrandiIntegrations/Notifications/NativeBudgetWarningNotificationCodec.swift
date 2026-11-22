import Foundation
import VeyrandiApplication
import VeyrandiCore

/// The text of a budget warning. The disclosure is already projected for privacy, so the codec never adds a name or
/// an amount that the projection removed.
enum NativeBudgetWarningNotificationCodec {
    static let base = "dev.po4yka.veyrandi.budget-warning."

    static func title(_ disclosure: SystemSurfaceBudgetWarning.Disclosure, locale: Locale) -> String {
        let language = NativeUpcomingDueNotificationCodec.language(locale)
        switch (disclosure, language) {
        case (.generic, .english): return "Budget"
        case (.generic, .russian): return "Бюджет"
        case (.shown(let envelope, _), .english): return "\(envelope) envelope"
        case (.shown(let envelope, _), .russian): return "Конверт «\(envelope)»"
        }
    }

    static func body(_ disclosure: SystemSurfaceBudgetWarning.Disclosure, locale: Locale) -> String {
        let language = NativeUpcomingDueNotificationCodec.language(locale)
        switch disclosure {
        case .generic:
            return language == .russian ? "Конверт превысил лимит." : "An envelope is over its limit."
        case .shown(_, let over):
            let value = NativeUpcomingDueNotificationCodec.money(.init(over), locale: locale)
            return language == .russian ? "Перерасход \(value) в этом периоде." : "Over by \(value) in this period."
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
