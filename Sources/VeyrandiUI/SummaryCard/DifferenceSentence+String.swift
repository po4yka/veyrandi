import Foundation
import VeyrandiApplication

extension DifferenceSentence {
    static func largest(_ largest: [DifferenceTotals.Share]) -> DifferenceSentence? {
        guard let first = largest.first else { return nil }
        let estimated = largest.contains(where: \.isEstimated)
        switch largest.count {
        case 1: return .largest(first.chip, first.amount, estimated: estimated)
        case 2: return .tie(first.chip.name, largest[1].chip.name, first.amount, estimated: estimated)
        default: return .tieCount(largest.count, first.amount, estimated: estimated)
        }
    }

    static func largest(_ largest: [DifferenceTotals.LifeShare]) -> DifferenceSentence? {
        guard let first = largest.first else { return nil }
        let estimated = largest.contains(where: \.isEstimated)
        switch largest.count {
        case 1: return .lifeLargest(first.chip, first.value, estimated: estimated)
        case 2: return .lifeTie(first.chip.name, largest[1].chip.name, first.value, estimated: estimated)
        default: return .lifeTieCount(largest.count, first.value, estimated: estimated)
        }
    }

    static func mark(_ value: String, _ estimated: Bool) -> String {
        estimated ? "\u{2248}\u{00A0}" + value : value
    }

    private func tie(_ text: Localizer, _ first: String, _ second: String, _ amount: String) -> String {
        text("\(first) and \(second) share the largest amount, \(amount) each.")
    }

    private func tieCount(_ text: Localizer, _ count: Int, _ amount: String) -> String {
        text("\(text("\(count) categories")) share the largest amount, \(amount) each.")
    }

    func string(_ text: Localizer) -> String {
        switch self {
        case .flow(let income, let expense):
            flow(text, income: income, expense: expense)
        case .largest(let chip, let amount, let estimated):
            text("The largest share went to \(chip.name): \(Self.mark(text.money(amount), estimated)).")
        case .tie(let first, let second, let amount, let estimated):
            tie(text, first, second, Self.mark(text.money(amount), estimated))
        case .tieCount(let count, let amount, let estimated):
            tieCount(text, count, Self.mark(text.money(amount), estimated))
        case .lifeSide(let value, let income, let estimated):
            lifeSide(text, value, income: income, estimated: estimated)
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

    func lifeSide(_ text: Localizer, _ value: NativeLifeTimeValue, income: Bool, estimated: Bool) -> String {
        if income {
            let hours = text.lifeTimeLong(value)
            return estimated
                ? text("You earned the equivalent of an estimated \(hours).")
                : text("You earned the equivalent of \(hours).")
        }
        let spent = text.lifeOfYours(value)
        return estimated ? text("You spent an estimated \(spent).") : text("You spent \(spent).")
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
        case .lifeFlow(let income, let expense, let estimated):
            lifeFlow(text, income: income, expense: expense, estimated: estimated)
        case .lifeLargest(let chip, let value, let estimated):
            text("Most of the time went to \(chip.name): \(Self.mark(text.lifeTimeLong(value), estimated)).")
        case .lifeTie(let first, let second, let value, let estimated):
            tie(text, first, second, Self.mark(text.lifeTimeLong(value), estimated))
        case .lifeTieCount(let count, let value, let estimated):
            tieCount(text, count, Self.mark(text.lifeTimeLong(value), estimated))
        default:
            text("Was it worth the time?")
        }
    }

    private func lifeFlow(
        _ text: Localizer, income: NativeLifeTimeValue?, expense: NativeLifeTimeValue?, estimated: [Bool]
    ) -> String {
        let earned = income.map { text.lifeTimeLong($0) } ?? ""
        let spent = expense.map { text.lifeTimeLong($0) } ?? ""
        switch (income.map { _ in estimated[0] }, expense.map { _ in estimated[1] }) {
        case (false, false): return text("You earned the equivalent of \(earned) and spent \(spent) of your life.")
        case (false, true):
            return text("You earned the equivalent of \(earned) and spent an estimated \(spent) of your life.")
        case (true, false):
            return text("You earned the equivalent of an estimated \(earned) and spent \(spent) of your life.")
        case (true, true):
            return text(
                "You earned the equivalent of an estimated \(earned) and spent an estimated \(spent) of your life.")
        case (false, nil): return text("You earned the equivalent of \(earned) and recorded no expense.")
        case (true, nil): return text("You earned the equivalent of an estimated \(earned) and recorded no expense.")
        case (nil, false): return text("You recorded no income and spent \(spent) of your life.")
        case (nil, true): return text("You recorded no income and spent an estimated \(spent) of your life.")
        case (nil, nil): return ""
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
