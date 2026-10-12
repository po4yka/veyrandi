// MemberImportVisibility needs Foundation for the String.LocalizationValue interpolation members;
// the unused_import analyzer does not see member-only uses.
// swiftlint:disable:next unused_import
import Foundation

extension DifferenceSentence {
    /// The sentence as VoiceOver reads it. The view renders the same keys with styled placeholders.
    func string(_ text: Localizer) -> String {
        switch self {
        case .flow(let income, let expense):
            flow(text, income: income, expense: expense)
        case .largest(let chip, let amount):
            text("The largest share went to \(chip.name) \(text.money(amount)).")
        case .tie(let first, let second, let amount):
            text("\(first) and \(second) share the largest amount, \(text.money(amount)) each.")
        case .tieCount(let count, let amount):
            text("\(text("\(count) categories")) share the largest amount, \(text.money(amount)) each.")
        case .earned(let side), .spent(let side):
            complete(text, side)
        case .incomplete(let missing):
            incomplete(text, missing)
        case .empty(let period):
            text("No records for \(period). Add a transaction or import a statement.")
        case .future(let month):
            text("\(month) has no records yet. Planned payments are on Planning.")
        case .error(let period):
            text("Records for \(period) could not be loaded. Your saved records are unchanged.")
        case .hidden(let period):
            text("Cash flow for \(period). Amounts are hidden.")
        }
    }

    /// A complete side of the Incomplete state.
    private func complete(_ text: Localizer, _ side: DifferenceTotals.Side) -> String {
        let amount = text.money(side.amount)
        if case .earned = self {
            if side.isEstimated { return text("You earned an estimated \(amount).") }
            return text("You earned \(amount).")
        }
        if side.isEstimated { return text("You spent an estimated \(amount).") }
        return text("You spent \(amount).")
    }

    private func incomplete(_ text: Localizer, _ missing: DifferenceTotals.MissingRates) -> String {
        let records =
            missing.currencyCodes.count == 1
            ? text("\(missing.recordCount) records in \(missing.currencyCodes[0])")
            : text("\(missing.recordCount) records in \(text("\(missing.currencyCodes.count) currencies"))")
        switch missing.side {
        case .expense: return text("The expense is incomplete: no current rate for \(records).")
        case .income: return text("The income is incomplete: no current rate for \(records).")
        case .both: return text("Income and expense are incomplete: no current rate for \(records).")
        }
    }

    private func flow(_ text: Localizer, income: DifferenceTotals.Side?, expense: DifferenceTotals.Side?) -> String {
        let earned = income.map { text.money($0.amount) } ?? ""
        let spent = expense.map { text.money($0.amount) } ?? ""
        switch (income?.isEstimated, expense?.isEstimated) {
        case (false, false): return text("You earned \(earned) and spent \(spent).")
        case (false, true): return text("You earned \(earned) and spent an estimated \(spent).")
        case (true, false): return text("You earned an estimated \(earned) and spent \(spent).")
        case (true, true): return text("You earned an estimated \(earned) and spent an estimated \(spent).")
        case (false, nil): return text("You earned \(earned) and recorded no expense.")
        case (true, nil): return text("You earned an estimated \(earned) and recorded no expense.")
        case (nil, false): return text("You recorded no income and spent \(spent).")
        case (nil, true): return text("You recorded no income and spent an estimated \(spent).")
        // Unreachable: a period without income and expense is the Empty or Future state.
        case (nil, nil): return ""
        }
    }
}
