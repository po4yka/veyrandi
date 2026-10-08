import SwiftUI
import VeyrandiCore

/// Data spans of a summary sentence: amounts, names, counts, and the period in the label color.
struct SentenceSpans {
    let text: Localizer

    func money(_ money: Money) -> Text { Text(verbatim: text.money(money)).foregroundStyle(.primary).monospacedDigit() }
    func data(_ string: String) -> Text { Text(verbatim: string).foregroundStyle(.primary) }
    func data(_ phrase: Text) -> Text { phrase.foregroundStyle(.primary) }
}

extension DifferenceSentence {
    /// The sentence with styled placeholders. It uses the same catalog keys as `string(_:)`; `chip` is the chip
    /// `Text` from `SummarySentence`.
    func text(_ spans: SentenceSpans, chip: Text) -> Text {
        switch self {
        case .flow(let income, let expense):
            flow(spans, income: income, expense: expense)
        case .largest(_, let amount):
            Text("The largest share went to \(chip) \(spans.money(amount)).", bundle: .module)
        case .tie(let first, let second, let amount):
            Text(
                "\(spans.data(first)) and \(spans.data(second)) share the largest amount, \(spans.money(amount)) each.",
                bundle: .module)
        case .tieCount(let count, let amount):
            tieCount(spans, count: count, amount: amount)
        case .earned(let side), .spent(let side):
            complete(spans, side)
        case .incomplete(let missing):
            incomplete(spans, missing)
        case .empty(let period):
            Text("No records for \(spans.data(period)). Add a transaction or import a statement.", bundle: .module)
        case .future(let month):
            Text("\(spans.data(month)) has no records yet. Planned payments are on Planning.", bundle: .module)
        case .error(let period):
            Text(
                "Records for \(spans.data(period)) could not be loaded. Your saved records are unchanged.",
                bundle: .module)
        case .hidden(let period):
            Text("Cash flow for \(spans.data(period)). Amounts are hidden.", bundle: .module)
        }
    }

    private func flow(_ spans: SentenceSpans, income: DifferenceTotals.Side?, expense: DifferenceTotals.Side?) -> Text {
        let earned = income.map { spans.money($0.amount) } ?? Text(verbatim: "")
        let spent = expense.map { spans.money($0.amount) } ?? Text(verbatim: "")
        switch (income?.isEstimated, expense?.isEstimated) {
        case (false, false): return Text("You earned \(earned) and spent \(spent).", bundle: .module)
        case (false, true): return Text("You earned \(earned) and spent an estimated \(spent).", bundle: .module)
        case (true, false): return Text("You earned an estimated \(earned) and spent \(spent).", bundle: .module)
        case (true, true):
            return Text("You earned an estimated \(earned) and spent an estimated \(spent).", bundle: .module)
        case (false, nil): return Text("You earned \(earned) and recorded no expense.", bundle: .module)
        case (true, nil): return Text("You earned an estimated \(earned) and recorded no expense.", bundle: .module)
        case (nil, false): return Text("You recorded no income and spent \(spent).", bundle: .module)
        case (nil, true): return Text("You recorded no income and spent an estimated \(spent).", bundle: .module)
        // Unreachable: a period without income and expense is the Empty or Future state.
        case (nil, nil): return Text(verbatim: "")
        }
    }

    private func tieCount(_ spans: SentenceSpans, count: Int, amount: Money) -> Text {
        let categories = spans.data(Text("\(count) categories", bundle: .module))
        return Text("\(categories) share the largest amount, \(spans.money(amount)) each.", bundle: .module)
    }

    /// A complete side of the Incomplete state.
    private func complete(_ spans: SentenceSpans, _ side: DifferenceTotals.Side) -> Text {
        let amount = spans.money(side.amount)
        if case .earned = self {
            if side.isEstimated { return Text("You earned an estimated \(amount).", bundle: .module) }
            return Text("You earned \(amount).", bundle: .module)
        }
        if side.isEstimated { return Text("You spent an estimated \(amount).", bundle: .module) }
        return Text("You spent \(amount).", bundle: .module)
    }

    private func incomplete(_ spans: SentenceSpans, _ missing: DifferenceTotals.MissingRates) -> Text {
        let count = missing.recordCount
        let currencies = Text("\(missing.currencyCodes.count) currencies", bundle: .module)
        let records = spans.data(
            missing.currencyCodes.count == 1
                ? Text("\(count) records in \(missing.currencyCodes[0])", bundle: .module)
                : Text("\(count) records in \(currencies)", bundle: .module))
        switch missing.side {
        case .expense: return Text("The expense is incomplete: no current rate for \(records).", bundle: .module)
        case .income: return Text("The income is incomplete: no current rate for \(records).", bundle: .module)
        case .both: return Text("Income and expense are incomplete: no current rate for \(records).", bundle: .module)
        }
    }
}
