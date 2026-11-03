import Foundation
import VeyrandiApplication
import VeyrandiCore

/// The words of the Check group of the budget editor. Each warning is one catalog sentence with its amounts as
/// arguments, because Russian puts the words around them in another order. Hidden mode replaces every amount.
enum NativeBudgetWarningText {
    static let hiddenAmount = "••••"

    enum Row: Hashable {
        case amountsHidden, noWarnings
        case warning(NativeBudgetWarning)
    }

    /// The rows of the Check group. Each warning, and its absence, tells a comparison of amounts, so hidden mode
    /// shows one row instead (DESIGN.md section 12).
    static func rows(_ warnings: [NativeBudgetWarning], hidden: Bool) -> [Row] {
        if hidden { return [.amountsHidden] }
        return warnings.isEmpty ? [.noWarnings] : warnings.map(Row.warning)
    }

    static func text(_ warning: NativeBudgetWarning, locale: Locale, hidden: Bool) -> String {
        let localizer = Localizer(locale: locale)
        func money(_ value: Money) -> String { hidden ? hiddenAmount : localizer.money(value) }
        switch warning.kind {
        case .noIncome(let limits):
            return localizer("Limits add up to \(money(limits)). No income is recorded this month.")
        case .overIncome(let limits, let income):
            return localizer("Limits add up to \(money(limits)). Income recorded this month is \(money(income)).")
        case .overCash(let limits, let cash):
            return localizer("Limits add up to \(money(limits)). You hold \(money(cash)) in cash accounts.")
        case .belowSpent(_, let name, let spent, let limit):
            return localizer("\(name) is already over: \(money(spent)) spent, limit \(money(limit)).")
        case .unbudgeted(let count, let spent):
            return localizer("Without an envelope: \(count) categories, \(money(spent)) spent this month.")
        }
    }

    /// A warning uses the triangle; the information row about spending without an envelope uses the circle.
    static func symbol(_ warning: NativeBudgetWarning) -> String {
        warning.isInformation ? "info.circle" : "exclamationmark.triangle"
    }
}
