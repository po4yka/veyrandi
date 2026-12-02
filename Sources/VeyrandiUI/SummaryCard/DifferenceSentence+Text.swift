import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct SentenceSpans {
    let text: Localizer
    var periodChip = false

    func period(_ string: String) -> Text {
        guard periodChip else { return data(string) }
        let joined = string.replacingOccurrences(of: " ", with: "\u{00A0}")
        return Text(verbatim: "\u{200A}\(joined)\u{200A}").foregroundStyle(Color.primary).monospacedDigit()
            .customAttribute(PeriodMark())
    }

    func money(_ money: Money) -> Text {
        Text(verbatim: text.money(money)).foregroundStyle(Color.primary).monospacedDigit()
    }
    func data(_ string: String) -> Text { Text(verbatim: string).foregroundStyle(Color.primary) }
    func data(_ phrase: Text) -> Text { phrase.foregroundStyle(Color.primary) }
}

extension DifferenceSentence {
    func text(_ spans: SentenceSpans, chip: Text) -> Text {
        switch self {
        case .flow(let income, let expense):
            flow(spans, income: income, expense: expense)
        case .largest(_, let amount):
            Text("The largest share went to \(chip): \(spans.money(amount)).", bundle: .module)
        case .tie(let first, let second, let amount):
            Text(
                "\(spans.data(first)) and \(spans.data(second)) share the largest amount, \(spans.money(amount)) each.",
                bundle: .module)
        case .tieCount(let count, let amount):
            tieCount(spans, count: count, amount: amount)
        case .lifeSide(let value, let income, let estimated):
            Text(verbatim: lifeSide(spans.text, value, income: income, estimated: estimated))
        case .earned(let side), .spent(let side):
            complete(spans, side)
        case .incomplete(let missing):
            incomplete(spans, missing)
        default:
            stateText(spans, chip: chip)
        }
    }

    private func stateText(_ spans: SentenceSpans, chip: Text) -> Text {
        switch self {
        case .empty(let period):
            Text("No records for \(spans.data(period)). Add a transaction or import a statement.", bundle: .module)
        case .future(let month):
            Text("\(spans.data(month)) has no records yet. Planned payments are on Planning.", bundle: .module)
        case .error:
            Text("Records could not be loaded. Your saved records are unchanged.", bundle: .module)
        case .hidden:
            Text("Amounts are hidden.", bundle: .module)
        default:
            lifeText(spans, chip: chip)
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
        case (nil, nil): return Text(verbatim: "")
        }
    }

    private func lifeText(_ spans: SentenceSpans, chip: Text) -> Text {
        switch self {
        case .lifeFlow(let income, let expense, let estimated):
            return lifeFlow(spans, income: income, expense: expense, estimated: estimated)
        case .lifeLargest(_, let value):
            let time = spans.data(spans.text.lifeTimeLong(value))
            return Text("Most of the time went to \(chip): \(time).", bundle: .module)
        case .lifeTie(let first, let second, let value):
            return lifeTie(spans, spans.data(first), spans.data(second), value)
        case .lifeTieCount(let count, let value):
            return lifeTieCount(spans, count: count, value: value)
        default:
            return Text("Was it worth the time?", bundle: .module)
        }
    }

    private func lifeTie(_ spans: SentenceSpans, _ first: Text, _ second: Text, _ value: NativeLifeTimeValue) -> Text {
        let time = spans.data(spans.text.lifeTimeLong(value))
        return Text("\(first) and \(second) share the largest amount, \(time) each.", bundle: .module)
    }

    private func lifeTieCount(_ spans: SentenceSpans, count: Int, value: NativeLifeTimeValue) -> Text {
        let categories = spans.data(Text("\(count) categories", bundle: .module))
        let time = spans.data(spans.text.lifeTimeLong(value))
        return Text("\(categories) share the largest amount, \(time) each.", bundle: .module)
    }

    private func lifeFlow(
        _ spans: SentenceSpans, income: NativeLifeTimeValue?, expense: NativeLifeTimeValue?, estimated: [Bool]
    ) -> Text {
        let earned = income.map { spans.data(spans.text.lifeTimeLong($0)) } ?? Text(verbatim: "")
        let spent = expense.map { spans.period(spans.text.lifeTimeLong($0)) } ?? Text(verbatim: "")
        switch (income.map { _ in estimated[0] }, expense.map { _ in estimated[1] }) {
        case (false, false):
            return Text("You earned the equivalent of \(earned) and spent \(spent) of your life.", bundle: .module)
        case (false, true):
            return Text(
                "You earned the equivalent of \(earned) and spent an estimated \(spent) of your life.", bundle: .module)
        case (true, false):
            return Text(
                "You earned the equivalent of an estimated \(earned) and spent \(spent) of your life.", bundle: .module)
        case (true, true):
            return Text(
                "You earned the equivalent of an estimated \(earned) and spent an estimated \(spent) of your life.",
                bundle: .module)
        case (false, nil):
            return Text("You earned the equivalent of \(earned) and recorded no expense.", bundle: .module)
        case (true, nil):
            return Text("You earned the equivalent of an estimated \(earned) and recorded no expense.", bundle: .module)
        case (nil, false): return Text("You recorded no income and spent \(spent) of your life.", bundle: .module)
        case (nil, true):
            return Text("You recorded no income and spent an estimated \(spent) of your life.", bundle: .module)
        case (nil, nil): return Text(verbatim: "")
        }
    }

    private func tieCount(_ spans: SentenceSpans, count: Int, amount: Money) -> Text {
        let categories = spans.data(Text("\(count) categories", bundle: .module))
        return Text("\(categories) share the largest amount, \(spans.money(amount)) each.", bundle: .module)
    }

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
