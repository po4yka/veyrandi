import Foundation
import VeyrandiApplication

extension DifferenceSentence {
    func string(_ text: Localizer) -> String {
        switch self {
        case .flow(let income, let expense):
            flow(text, income: income, expense: expense)
        case .largest(let chip, let amount):
            text("The largest share went to \(chip.name): \(text.money(amount)).")
        case .tie(let first, let second, let amount):
            text("\(first) and \(second) share the largest amount, \(text.money(amount)) each.")
        case .tieCount(let count, let amount):
            text("\(text("\(count) categories")) share the largest amount, \(text.money(amount)) each.")
        case .lifeSide(let value, let income):
            lifeSide(text, value, income: income, words: \.spoken)
        case .earned(let side), .spent(let side):
            complete(text, side)
        case .incomplete(let missing):
            incomplete(text, missing)
        default:
            stateString(text)
        }
    }

    private func stateString(_ text: Localizer) -> String {
        switch self {
        case .empty(let period):
            text("No records for \(period). Add a transaction or import a statement.")
        case .future(let month):
            text("\(month) has no records yet. Planned payments are on Planning.")
        case .error:
            text("Records could not be loaded. Your saved records are unchanged.")
        case .hidden:
            text("Amounts are hidden.")
        default:
            lifeString(text)
        }
    }

    func lifeSide(_ text: Localizer, _ value: FigureTime, income: Bool, words: KeyPath<FigureWords, String>) -> String {
        income
            ? text("You earned the equivalent of \(value.phrase[keyPath: words]).")
            : text("You spent \(value.life[keyPath: words]).")
    }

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
        let currencyCount: String.LocalizationValue = "\(missing.currencyCodes.count) currencies"
        let records =
            missing.currencyCodes.count == 1
            ? text("\(missing.recordCount) records in \(missing.currencyCodes[0])")
            : text("\(missing.recordCount) records in \(text(currencyCount))")
        switch missing.side {
        case .expense: return text("The expense is incomplete: no current rate for \(records).")
        case .income: return text("The income is incomplete: no current rate for \(records).")
        case .both: return text("Income and expense are incomplete: no current rate for \(records).")
        }
    }

    private func lifeString(_ text: Localizer) -> String {
        switch self {
        case .lifeFlow(let income, let expense):
            lifeFlow(text, income: income?.phrase.spoken, expense: expense?.phrase.spoken)
        case .lifeLargest(let chip, let value):
            text("Most of the time went to \(chip.name): \(value.phrase.spoken).")
        case .lifeTie(let first, let second, let value):
            text("\(first) and \(second) share the largest amount, \(value.phrase.spoken) each.")
        case .lifeTieCount(let count, let value):
            text("\(text("\(count) categories")) share the largest amount, \(value.phrase.spoken) each.")
        default:
            text("Was it worth the time?")
        }
    }

    private func lifeFlow(_ text: Localizer, income earned: String?, expense spent: String?) -> String {
        switch (earned, spent) {
        case (let earned?, let spent?):
            text("You earned the equivalent of \(earned) and spent \(spent) of your life.")
        case (let earned?, nil): text("You earned the equivalent of \(earned) and recorded no expense.")
        case (nil, let spent?): text("You recorded no income and spent \(spent) of your life.")
        case (nil, nil): ""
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
        case (nil, nil): return ""
        }
    }
}
