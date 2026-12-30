#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCategoryText {
        struct Figure {
            let name: String
            let money: ExactQuantity?
            let isEstimated: Bool
            let life: NativeLifeTimeReportParts?
            let records: Int
        }

        let locale: Locale
        let figures: FigureRenderer

        private var localizer: Localizer { Localizer(locale: locale) }

        func figure(_ step: NativeCategoryHistory.Step) -> Figure {
            .init(
                name: OverviewPresentation.period(step.period, locale: locale), money: step.amount,
                isEstimated: step.isEstimated, life: step.life, records: step.events.count)
        }

        func figure(_ part: NativeCategoryHistory.Part) -> Figure {
            .init(
                name: name(part.kind), money: part.amount, isEstimated: part.isEstimated, life: part.life,
                records: part.events.count)
        }

        func name(_ kind: NativeCategoryPartKind) -> String {
            switch kind {
            case .named(let name): name
            case .other: localizer("Other")
            case .repeating: localizer("Repeating payments")
            case .single: localizer("Other records")
            }
        }

        func time(_ figure: Figure) -> (shown: String, spoken: String)? {
            guard let life = figure.life, figure.money != nil else { return nil }
            return figures.spending(life, money: figure.money, estimated: figure.isEstimated)
        }

        func spoken(_ figure: Figure, hidden: Bool) -> String {
            let records = localizer("\(figure.records) records")
            guard !hidden, let money = OverviewPresentation.money(figure.money) else {
                return figure.name + ", " + records
            }
            let amount =
                time(figure)?.spoken
                ?? OverviewPresentation.spoken(money, estimated: figure.isEstimated, locale: locale)
            return [figure.name, amount, records].joined(separator: ", ")
        }

        func days(_ days: FinancialDateRange, beside period: FinancialDateRange) -> String {
            guard days.start.year == period.start.year, days.end.year == period.end.year,
                let first = NativeFinancialDay.display(days.start), let last = NativeFinancialDay.display(days.end)
            else { return OverviewPresentation.period(days, locale: locale) }
            let style = Date.IntervalFormatStyle().month(.abbreviated).day().shown(in: locale)
            return DifferencePeriod.unbreakable(style.format(first..<last))
        }

        func track(_ history: NativeCategoryHistory, range: NativeAnalyticsRange) -> String? {
            guard let baseline = history.baseline else { return nil }
            guard case .previous = baseline.kind else { return localizer("Usual") }
            guard let period = history.earlier.first?.period, let start = NativeFinancialDay.display(period.start)
            else { return nil }
            let style = Date.FormatStyle(capitalizationContext: .beginningOfSentence)
            return switch range {
            case .week: days(period, beside: history.period)
            case .month: start.formatted(style.month(.wide).shown(in: locale))
            case .year: start.formatted(style.year().shown(in: locale))
            }
        }

        func usual(_ history: NativeCategoryHistory) -> (shown: String, spoken: String)? {
            guard let baseline = history.baseline else { return nil }
            return figures.block { basis in
                FigureBlock(entries: [
                    FigureEntry(
                        hours: basis.baseline(history), money: baseline.amount.value, as: .level,
                        estimated: baseline.isEstimated)
                ])
            }?.first?.text
        }

        func comparison(_ history: NativeCategoryHistory) -> (shown: String, spoken: String)? {
            guard let baseline = history.baseline, let change = OverviewPresentation.money(baseline.change),
                let size = size(change, in: history, estimated: baseline.isEstimated)
            else { return nil }
            let sentence = { (amount: String) in
                switch baseline.kind {
                case .usual:
                    if change.isZero { return localizer("Spent the same as usual.") }
                    return change.isNegative
                        ? localizer("Spent \(amount) less than usual.") : localizer("Spent \(amount) more than usual.")
                case .previous(let earlier):
                    let days = days(earlier, beside: history.period)
                    if change.isZero { return localizer("Spent the same as in \(days).") }
                    return change.isNegative
                        ? localizer("Spent \(amount) less than in \(days).")
                        : localizer("Spent \(amount) more than in \(days).")
                }
            }
            return (sentence(size.shown), sentence(size.spoken))
        }

        private func size(
            _ change: Money, in history: NativeCategoryHistory, estimated: Bool
        ) -> (shown: String, spoken: String)? {
            let money = change.isNegative ? change.negated() : change
            guard figures.showsTime else {
                return (
                    NativeAnalyticsText.amount(money, estimated: estimated, locale: locale),
                    OverviewPresentation.spoken(money, estimated: estimated, locale: locale)
                )
            }
            return figures.block { basis in
                let (now, then) = (basis.expense(history.life)?.expense, basis.baseline(history))
                let hours =
                    change.isNegative ? NativeLifeTime.difference(then, now) : NativeLifeTime.difference(now, then)
                return FigureBlock(entries: [
                    FigureEntry(
                        hours: hours, money: ExactRational(money.amount), as: .level, estimated: estimated,
                        phrase: true)
                ])
            }?.first?.text
        }
    }
#endif
