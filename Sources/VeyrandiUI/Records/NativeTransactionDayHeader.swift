#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionDayHeader: View {
        let day: NativeTransactionDay
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var life: (income: (shown: String, spoken: String)?, expense: (shown: String, spoken: String)?)? {
            guard figures.showsTime, let income = day.totals.life?.income, let expense = day.totals.life?.expense,
                let entries = Self.entries(day), let texts = figures.texts(entries)
            else { return nil }
            return (income.isZero ? nil : texts[0], expense.isZero ? nil : texts[1])
        }

        static func entries(_ day: NativeTransactionDay) -> [FigureEntry]? {
            guard let flow = day.totals.life, let income = flow.income, let expense = flow.expense else { return nil }
            let spent = NativeLifeTime.difference(.zero, expense)
            let lines = day.totals.lines
            return [
                FigureEntry(
                    hours: income, money: FigureEntry.sign(of: lines.map { ExactRational($0.income.amount) }),
                    as: .income, estimated: false),
                FigureEntry(
                    hours: spent,
                    money: FigureEntry.sign(of: lines.map { ExactRational($0.expense.amount) })
                        .flatMap { NativeLifeTime.difference(.zero, $0) },
                    as: spent?.isNegative == true ? .cost : .change, estimated: false),
            ]
        }

        var body: some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: NativeTransactionDayText(locale: locale).label(day.date, today: today))
                    Spacer(minLength: 12)
                    total(alignment: .trailing)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: NativeTransactionDayText(locale: locale).label(day.date, today: today))
                    total(alignment: .leading)
                }
            }
            .font(Font.allo(.footnote, weight: .medium))
            .foregroundStyle(Lumen.secondaryInk)
            .textCase(nil)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("native.transactions.day.\(day.date.year)-\(day.date.month)-\(day.date.day)")
        }

        @ViewBuilder private func total(alignment: HorizontalAlignment) -> some View {
            if !hidden {
                let localizer = Localizer(locale: locale)
                if let life {
                    amounts(income: life.income, expense: life.expense, alignment: alignment)
                } else {
                    VStack(alignment: alignment, spacing: 2) {
                        ForEach(day.totals.lines, id: \.self) { line in
                            let income = localizer.money(line.income, signed: true)
                            let spent = localizer.money(line.expense.negated(), signed: true)
                            amounts(
                                income: line.income.isZero ? nil : (income, income),
                                expense: line.expense.isZero ? nil : (spent, spent), alignment: alignment)
                        }
                    }
                }
            }
        }

        private func amounts(
            income: (shown: String, spoken: String)?, expense: (shown: String, spoken: String)?,
            alignment: HorizontalAlignment
        ) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { dayFigures(income: income, expense: expense) }
                VStack(alignment: alignment, spacing: 4) { dayFigures(income: income, expense: expense) }
            }
            .monospacedDigit()
        }

        @ViewBuilder private func dayFigures(
            income: (shown: String, spoken: String)?, expense: (shown: String, spoken: String)?
        ) -> some View {
            if let income {
                Text(verbatim: income.shown).fittedFigure().accessibilityLabel(Text(verbatim: income.spoken))
                    .foregroundStyle(Color("OverviewPositive", bundle: .presentation))
                    .contentTransition(reduceMotion ? .identity : .numericText())
            }
            if let expense {
                Text(verbatim: expense.shown).fittedFigure().accessibilityLabel(Text(verbatim: expense.spoken))
                    .contentTransition(reduceMotion ? .identity : .numericText())
            }
        }
    }

    struct NativeTransactionDayText {
        let locale: Locale

        private func day(before today: FinancialDate) -> FinancialDate? {
            do {
                return try today.adding(days: -1)
            } catch {
                NativeFailureLog.record("transaction day label", error)
                return nil
            }
        }

        func label(_ date: FinancialDate, today: FinancialDate?) -> String {
            guard let shown = NativeFinancialDay.display(date) else { return Localizer(locale: locale)("Unavailable") }
            var style = Date.FormatStyle().shown(in: locale).weekday(.abbreviated).day().month(.abbreviated)
            if let today, today.year != date.year { style = style.year() }
            let text = shown.formatted(style)
            let localizer = Localizer(locale: locale)
            if date == today { return localizer("Today") + " · " + text }
            if let today, let yesterday = day(before: today), date == yesterday {
                return localizer("Yesterday") + " · " + text
            }
            return text
        }
    }

    struct NativeTransactionDayBlock: ViewModifier {
        let day: NativeTransactionDay
        @Figures private var figures
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?

        private var inTime: Bool {
            guard figures.showsTime, let header = NativeTransactionDayHeader.entries(day) else { return false }
            do {
                let rows = try day.records.flatMap { event in
                    try event.components.compactMap {
                        try NativeTransactionRow.entry($0, in: event, refunds: ledger?.lifeTimeRefunds)
                    }
                }
                return figures.times(header + rows) != nil
            } catch {
                NativeFailureLog.record("transaction day time", error)
                return false
            }
        }

        func body(content: Content) -> some View {
            content.environment(\.lifeTimeUnit, inTime)
        }
    }
#endif
