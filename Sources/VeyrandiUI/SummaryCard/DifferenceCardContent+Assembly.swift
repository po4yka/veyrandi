import Foundation
import VeyrandiCore

extension DifferenceCardContent {
    /// The derived fields of one card, before they are stored.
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
        var accessibilityLabel = ""

        init(summary: DifferenceSummary, locale: Locale) {
            let text = Localizer(locale: locale)
            let timing = summary.period.timing
            period = summary.period.text(locale: locale)
            // The precedence of the spec: Loading, Error, Incomplete, Future, Empty, Estimate, Values.
            switch summary.phase {
            case .loading:
                menu = menuActions(text, chip: nil, hidden: summary.isHidden)
                accessibilityLabel = Localizer.endingOnce(text("Difference, Loading, \(period)."))
                return
            case .failed:
                noFigure(.error, word: text("Unavailable"), sentence: .error(period: period))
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
                    values(totals, inProgress: timing == .inProgress)
                }
            }
            if summary.isHidden { hide(summary.currency) }
            self.text = sentences.map { $0.string(text) }.joined(separator: " ")
            chipTrailing = trailingPunctuation(text)
            caption = captionText(text)
            menu = menuActions(text, chip: chip, hidden: summary.isHidden)
            accessibilityLabel = "\(labelHead(text, locale: locale)) \(self.text)"
        }

        /// The punctuation after the chip in the resolved sentence, for the fit rule; a translation can move it.
        private func trailingPunctuation(_ text: Localizer) -> String {
            let marker = "\u{FFFC}"
            guard let chip,
                case .largest(_, let amount)? = sentences.first(where: { if case .largest = $0 { true } else { false } }
                )
            else { return "" }
            let probe = SummaryChip(kind: chip.kind, name: marker, glyph: chip.glyph)
            let resolved = DifferenceSentence.largest(probe, amount).string(text)
            guard let name = resolved.range(of: marker) else { return "" }
            return String(resolved[name.upperBound...].prefix { ".,:;!?".contains($0) })
        }

        /// Hidden mode removes amounts, signs, direction words, and the chip; states without an amount stay.
        private mutating func hide(_ currency: Currency) {
            switch state {
            case .values, .estimate:
                hero = .hidden(currency)
                sentences = [.hidden(period: period)]
                chip = nil
            case .incomplete:
                sentences = [.hidden(period: period)]
            case .empty, .future, .error, .loading:
                break
            }
        }

        /// A state with a word in place of the figure shows no status.
        private mutating func noFigure(_ state: State, word: String, sentence: DifferenceSentence) {
            self.state = state
            hero = .word(word)
            sentences = [sentence]
        }

        private mutating func values(_ totals: DifferenceTotals, inProgress: Bool) {
            let estimated = totals.income?.isEstimated == true || totals.expense?.isEstimated == true
            state = estimated ? .estimate : .values
            hero = .value(totals.difference)
            status = estimated ? .estimate : inProgress ? .inProgress : nil
            sentences = [.flow(income: totals.income, expense: totals.expense)]
            if totals.expense != nil, let share = Self.largestSentence(totals.largest) {
                sentences.append(share)
                if case .largest(let named, _) = share { chip = named }
            }
        }

        /// Each complete side with records keeps its own sentence; the second sentence names the incomplete side.
        private mutating func incomplete(
            _ totals: DifferenceTotals, missing: DifferenceTotals.MissingRates, inProgress: Bool, text: Localizer
        ) {
            let income = missing.side == .expense ? totals.income : nil
            let expense = missing.side == .income ? totals.expense : nil
            let estimated = income?.isEstimated == true || expense?.isEstimated == true
            state = .incomplete
            hero = .word(text("Incomplete"))
            status = estimated ? .estimate : inProgress ? .inProgress : nil
            sentences = [income.map { .earned($0) }, expense.map { .spent($0) }, .incomplete(missing)].compactMap { $0 }
            action = Action(intent: .addRate, title: text("Add rate"), glyph: .system("plus"))
        }

        /// One category gets a chip; a tie names two categories or counts more, and ranks none of them.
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
    /// The Difference card names categories only; it has no route for an account or a trip chip.
    var openIntent: DifferenceCardIntent? {
        switch kind {
        case .category(let id, _): .openCategory(id)
        case .uncategorized: .openCategory(nil)
        case .account, .trip, .subscription: nil
        }
    }
}
