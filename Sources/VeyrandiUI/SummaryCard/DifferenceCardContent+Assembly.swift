import Foundation
import VeyrandiApplication
import VeyrandiCore

extension DifferenceCardContent {
    struct Assembly {
        var state: State = .loading
        var hero: Hero = .placeholder
        var period = ""
        var status: Status?
        var caption = ""
        var sentences: [DifferenceSentence] = []
        var text = ""
        var chip: SummaryChip?
        var chipTrailing = ""
        var action: Action?
        var menu: [Action] = []
        var accessibilityHeading = ""
        var accessibilityLabel = ""

        init(summary: DifferenceSummary, locale: Locale) {
            let text = Localizer(locale: locale)
            let timing = summary.period.timing
            period = summary.period.text(locale: locale)
            switch summary.phase {
            case .loading:
                menu = menuActions(text, chip: nil, hidden: summary.isHidden)
                accessibilityLabel = Localizer.endingOnce(text("Difference, Loading, \(period)."))
                accessibilityHeading = accessibilityLabel
                return
            case .failed:
                noFigure(.error, word: text("Unavailable"), sentence: .error)
                action = Action(intent: .retry, title: text("Retry"), glyph: .system("arrow.clockwise"))
            case .loaded(let totals):
                if let missing = totals.missingRates {
                    incomplete(totals, missing: missing, inProgress: timing == .inProgress, text: text)
                } else if totals.income == nil, totals.expense == nil, timing == .future {
                    noFigure(.future, word: text("No records"), sentence: .future(month: summary.period.month(locale)))
                } else if totals.income == nil, totals.expense == nil {
                    noFigure(.empty, word: text("No records"), sentence: .empty(period: period))
                    action = Action(intent: .addTransaction, title: text("Add transaction"), glyph: .system("plus"))
                } else {
                    values(totals, inProgress: timing == .inProgress, text: text)
                }
            }
            if summary.isHidden { hide(summary.currency) }
            self.text = sentences.map { $0.string(text) }.joined(separator: " ")
            chipTrailing = trailingPunctuation(text)
            caption = captionText(text)
            menu = menuActions(text, chip: chip, hidden: summary.isHidden)
            accessibilityHeading = labelHead(text, locale: locale)
            accessibilityLabel = "\(accessibilityHeading) \(self.text)"
        }

        private func trailingPunctuation(_ text: Localizer) -> String {
            let marker = "\u{FFFC}"
            guard let chip else { return "" }
            let probe = SummaryChip(kind: chip.kind, name: marker, glyph: chip.glyph)
            let named = sentences.compactMap { sentence -> DifferenceSentence? in
                switch sentence {
                case .largest(_, let amount): .largest(probe, amount)
                case .lifeLargest(_, let value): .lifeLargest(probe, value)
                default: nil
                }
            }
            guard let resolved = named.first?.string(text) else { return "" }
            guard let name = resolved.range(of: marker) else { return "" }
            return String(resolved[name.upperBound...].prefix { ".,:;!?".contains($0) })
        }

        private mutating func hide(_ currency: Currency) {
            switch state {
            case .values, .estimate:
                hero = .hidden(currency)
                sentences = [.hidden]
                chip = nil
            case .incomplete:
                sentences = [.hidden]
            case .empty, .future, .error, .loading:
                break
            }
        }

        private mutating func noFigure(_ state: State, word: String, sentence: DifferenceSentence) {
            self.state = state
            hero = .word(word)
            sentences = [sentence]
        }

        private mutating func values(_ totals: DifferenceTotals, inProgress: Bool, text: Localizer) {
            let estimated = totals.income?.isEstimated == true || totals.expense?.isEstimated == true
            state = estimated ? .estimate : .values
            hero = .value(totals.difference)
            status = estimated ? .estimate : inProgress ? .inProgress : nil
            if let life = totals.life {
                lifeValues(life, totals: totals, text: text)
                return
            }
            sentences = [.flow(income: totals.income, expense: totals.expense)]
            if totals.expense != nil, let share = Self.largestSentence(totals.largest) {
                sentences.append(share)
                if case .largest(let named, _) = share { chip = named }
            }
        }

        private mutating func lifeValues(_ life: DifferenceTotals.Life, totals: DifferenceTotals, text: Localizer) {
            let complete =
                (totals.income == nil || life.income != nil) && (totals.expense == nil || life.expense != nil)
            if complete, let difference = life.difference {
                hero = .time(difference)
                sentences = [
                    .lifeFlow(
                        income: totals.income == nil ? nil : life.income,
                        expense: totals.expense == nil ? nil : life.expense,
                        estimated: [totals.income?.isEstimated == true, totals.expense?.isEstimated == true])
                ]
            } else {
                hero = .word(text("Unavailable"))
                sentences = Self.sideSentences(income: totals.income, expense: totals.expense, life: life)
            }
            if let first = life.largest.first, totals.expense != nil {
                switch life.largest.count {
                case 1:
                    sentences.append(.lifeLargest(first.chip, first.value))
                    chip = first.chip
                case 2: sentences.append(.lifeTie(first.chip.name, life.largest[1].chip.name, first.value))
                default: sentences.append(.lifeTieCount(life.largest.count, first.value))
                }
            }
            if totals.expense != nil, life.expense?.hours.isPositive == true { sentences.append(.reflection) }
        }

        private static func sideSentences(
            income: DifferenceTotals.Side?, expense: DifferenceTotals.Side?, life: DifferenceTotals.Life?
        ) -> [DifferenceSentence] {
            let earned = income.map { side in
                life?.income.map { DifferenceSentence.lifeSide($0, income: true, estimated: side.isEstimated) }
                    ?? .earned(side)
            }
            let spent = expense.map { side in
                life?.expense.map { DifferenceSentence.lifeSide($0, income: false, estimated: side.isEstimated) }
                    ?? .spent(side)
            }
            return [earned, spent].compactMap { $0 }
        }

        private mutating func incomplete(
            _ totals: DifferenceTotals, missing: DifferenceTotals.MissingRates, inProgress: Bool, text: Localizer
        ) {
            let income = missing.side == .expense ? totals.income : nil
            let expense = missing.side == .income ? totals.expense : nil
            let estimated = income?.isEstimated == true || expense?.isEstimated == true
            state = .incomplete
            hero = .word(text("Incomplete"))
            status = estimated ? .estimate : inProgress ? .inProgress : nil
            sentences = Self.sideSentences(income: income, expense: expense, life: totals.life) + [.incomplete(missing)]
            action = Action(intent: .addRate, title: text("Add rate"), glyph: .system("plus"))
        }

        private static func largestSentence(_ largest: [DifferenceTotals.Share]) -> DifferenceSentence? {
            guard let first = largest.first else { return nil }
            switch largest.count {
            case 1: return .largest(first.chip, first.amount)
            case 2: return .tie(first.chip.name, largest[1].chip.name, first.amount)
            default: return .tieCount(largest.count, first.amount)
            }
        }

        private func statusText(_ text: Localizer) -> String? {
            switch status {
            case .inProgress: text("in progress")
            case .estimate: text("Estimate")
            case nil: nil
            }
        }

        private func captionText(_ text: Localizer) -> String {
            guard let status = statusText(text) else { return text("Difference\u{00A0}· \(period)") }
            return text("Difference\u{00A0}· \(period)\u{00A0}· \(status)")
        }

        private func labelHead(_ text: Localizer, locale: Locale) -> String {
            let figure: String
            switch hero {
            case .value(let value): figure = String(HeroFigure.parts(for: .amount(value), locale: locale).characters)
            case .time(let value): figure = text.lifeTimeLong(value, signed: true)
            case .word(let word): figure = word
            case .hidden, .placeholder:
                guard let status = statusText(text) else {
                    return Localizer.endingOnce(text(key: "label.hidden.period", "Difference, \(period)."))
                }
                return text(key: "label.hidden.period.status", "Difference, \(period), \(status).")
            }
            guard let status = statusText(text) else {
                return Localizer.endingOnce(text("Difference, \(figure), \(period)."))
            }
            return text("Difference, \(figure), \(period), \(status).")
        }

        private func menuActions(_ text: Localizer, chip: SummaryChip?, hidden: Bool) -> [Action] {
            var actions = [Action(intent: .openDetail, title: text("Open Cash flow"), glyph: .system("chart.bar"))]
            if hidden {
                actions.append(Action(intent: .showAmounts, title: text("Show amounts"), glyph: .system("eye")))
                return actions
            }
            if let chip, let intent = chip.openIntent {
                actions.append(
                    Action(intent: intent, title: text("Open \(chip.name)"), glyph: .bundled(chip.style.glyph)))
            }
            if status == .estimate {
                actions.append(
                    Action(intent: .conversionBasis, title: text("Conversion basis"), glyph: .system("info.circle")))
            }
            actions.append(Action(intent: .showAsList, title: text("Show as list"), glyph: .system("list.bullet")))
            actions.append(Action(intent: .hideAmounts, title: text("Hide amounts"), glyph: .system("eye.slash")))
            return actions
        }
    }
}

extension SummaryChip {
    var openIntent: DifferenceCardIntent? {
        switch kind {
        case .category(let id, _): .openCategory(id)
        case .uncategorized: .openCategory(nil)
        case .account, .trip, .subscription: nil
        }
    }
}
