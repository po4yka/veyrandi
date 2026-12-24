import SwiftUI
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

    func money(_ money: Money, estimated: Bool = false) -> Text {
        Text(verbatim: DifferenceSentence.mark(text.money(money), estimated))
            .foregroundStyle(Color.primary).monospacedDigit()
    }
    func data(_ string: String) -> Text { Text(verbatim: string).foregroundStyle(Color.primary) }
    func data(_ phrase: Text) -> Text { phrase.foregroundStyle(Color.primary) }
    func sentence(_ sentence: String, data: String) -> Text {
        var styled = AttributedString(sentence)
        if let range = styled.range(of: data) { styled[range].foregroundColor = Color.primary }
        return Text(styled)
    }
}

extension DifferenceSentence {
    func text(_ spans: SentenceSpans, chip: Text) -> Text {
        switch self {
        case .flow(let income, let expense):
            flow(spans, income: income, expense: expense)
        case .largest(_, let amount, let estimated):
            Text("The largest share went to \(chip): \(spans.money(amount, estimated: estimated)).", bundle: .module)
        case .tie(let first, let second, let amount, let estimated):
            tie(spans, spans.data(first), spans.data(second), spans.money(amount, estimated: estimated))
        case .tieCount(let count, let amount, let estimated):
            tieCount(spans, count: count, amount: spans.money(amount, estimated: estimated))
        case .lifeSide(let value, let income):
            Text(verbatim: lifeSide(spans.text, value, income: income, words: \.shown))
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
            spans.sentence(
                spans.text("No records for \(period). Add a transaction or import a statement."), data: period)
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
        case .lifeFlow(let income, let expense):
            return lifeFlow(spans, income: income, expense: expense)
        case .lifeLargest(_, let value):
            let time = spans.data(value.phrase.shown)
            return Text("Most of the time went to \(chip): \(time).", bundle: .module)
        case .lifeTie(let first, let second, let value):
            return tie(spans, spans.data(first), spans.data(second), spans.data(value.phrase.shown))
        case .lifeTieCount(let count, let value):
            return tieCount(spans, count: count, amount: spans.data(value.phrase.shown))
        default:
            return Text("Was it worth the time?", bundle: .module)
        }
    }

    private func tie(_ spans: SentenceSpans, _ first: Text, _ second: Text, _ amount: Text) -> Text {
        Text("\(first) and \(second) share the largest amount, \(amount) each.", bundle: .module)
    }

    private func lifeFlow(_ spans: SentenceSpans, income: FigureTime?, expense: FigureTime?) -> Text {
        let earned = income.map { spans.data($0.phrase.shown) }
        let spent = expense.map { spans.period($0.phrase.shown) }
        switch (earned, spent) {
        case (let earned?, let spent?):
            return Text("You earned the equivalent of \(earned) and spent \(spent) of your life.", bundle: .module)
        case (let earned?, nil):
            return Text("You earned the equivalent of \(earned) and recorded no expense.", bundle: .module)
        case (nil, let spent?): return Text("You recorded no income and spent \(spent) of your life.", bundle: .module)
        case (nil, nil): return Text(verbatim: "")
        }
    }

    private func tieCount(_ spans: SentenceSpans, count: Int, amount: Text) -> Text {
        let categories = spans.data(Text("\(count) categories", bundle: .module))
        return Text("\(categories) share the largest amount, \(amount) each.", bundle: .module)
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
