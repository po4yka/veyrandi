#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionSummary: View {
        let count: Int
        let totals: NativeTransactionTotals
        var days: [NativeTransactionDay] = []
        var countOnly = false
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private struct LifeLine {
            let income: FigureTime
            let expense: FigureTime
            let difference: FigureTime
        }

        private var life: LifeLine? {
            guard figures.showsTime, !days.isEmpty,
                let entries = Self.entries(days.map(\.totals.life), lines: totals.lines),
                let times = figures.times(entries)
            else { return nil }
            return LifeLine(income: times[0], expense: times[1], difference: times[2])
        }

        static func entries(
            _ flows: [NativeLifeTimeFlow?], lines: [NativeTransactionTotals.Line]
        ) -> [FigureEntry]? {
            var income: ExactRational? = .zero
            var expense: ExactRational? = .zero
            for flow in flows {
                guard let flow else { return nil }
                income = NativeLifeTime.sum(income, flow.income)
                expense = NativeLifeTime.sum(expense, flow.expense)
            }
            return [
                FigureEntry(
                    hours: income, money: FigureEntry.sign(of: lines.map { ExactRational($0.income.amount) }),
                    as: .level, estimated: false),
                FigureEntry(
                    hours: expense, money: FigureEntry.sign(of: lines.map { ExactRational($0.expense.amount) }),
                    as: .level, estimated: false),
                FigureEntry(
                    hours: NativeLifeTime.difference(income, expense),
                    money: FigureEntry.sign(of: lines.map { ExactRational($0.difference.amount) }), as: .change,
                    estimated: false),
            ]
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                let countLabel = Text.shell("\(count) records").font(.footnote).foregroundStyle(Lumen.secondaryInk)
                if hidden || countOnly {
                    countLabel
                } else {
                    let time = life
                    let byCurrency = time == nil && totals.lines.count > 1
                    let title = Text.shell(byCurrency ? "Difference by currency" : "Difference").font(.subheadline)
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            title.fixedSize()
                            Spacer(minLength: 4)
                            countLabel.fixedSize()
                        }
                        VStack(alignment: .leading) {
                            title
                            countLabel
                        }
                    }
                    let stack = VStack(spacing: Lumen.cardGap) { tiles(sideBySide: false) }
                        .fixedSize(horizontal: false, vertical: true)
                    if let time {
                        timeTile(time)
                    } else if totals.lines.count > 2 || textSize.isAccessibilitySize {
                        stack
                    } else {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: Lumen.cardGap) { tiles(sideBySide: true) }
                                .fixedSize(horizontal: false, vertical: true)
                            stack
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text.shell("Matching record summary"))
            .accessibilityValue(spokenValue)
            .accessibilityIdentifier("native.transactions.summary")
        }

        private func tiles(sideBySide: Bool) -> some View {
            ForEach(totals.lines, id: \.self) { tile($0, sideBySide: sideBySide) }
        }

        private func timeTile(_ time: LifeLine) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenMoneyText(money: nil, time: time.difference.text)
                VStack(alignment: .leading, spacing: 4) {
                    part("Income", text: time.income.shown, stacked: textSize.isAccessibilitySize)
                    part("Expense", text: time.expense.shown, stacked: textSize.isAccessibilitySize)
                }
                .font(.footnote).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lumenCard(padding: 16, hue: time.difference.hours.isNegative ? Lumen.overspend : Lumen.income)
        }

        private func tile(_ line: NativeTransactionTotals.Line, sideBySide: Bool) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenMoneyText(money: line.difference, signed: true)
                if sideBySide {
                    ZStack(alignment: .leading) {
                        parts(line, stacked: false).fixedSize().hidden().accessibilityHidden(true)
                        parts(line, stacked: false)
                    }
                } else {
                    ViewThatFits(in: .horizontal) {
                        parts(line, stacked: false).fixedSize()
                        parts(line, stacked: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lumenCard(padding: 12, hue: line.difference.amount.decimalValue < 0 ? Lumen.overspend : Lumen.income)
        }

        private func parts(_ line: NativeTransactionTotals.Line, stacked: Bool) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                let localizer = Localizer(locale: locale)
                part("Income", text: localizer.money(line.income, signed: false), stacked: stacked)
                part("Expense", text: localizer.money(line.expense, signed: false), stacked: stacked)
            }
            .font(.footnote).lineLimit(1)
        }

        @ViewBuilder
        private func part(_ title: LocalizedStringKey, text: String, stacked: Bool) -> some View {
            let label = Text.shell(title).foregroundStyle(Lumen.secondaryInk)
            let value = Text(verbatim: text).monospacedDigit()
            if stacked {
                label
                value.fittedFigure()
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    label
                    Spacer(minLength: 4)
                    value
                }
            }
        }

        private var spokenValue: String {
            let localizer = Localizer(locale: locale)
            let amounts: [String]
            if hidden {
                amounts = []
            } else if let time = life {
                amounts = [
                    localizer("Difference, \(time.difference.spoken)"),
                    localizer("Income, equivalent of \(time.income.spoken)"),
                    localizer("Expense, \(time.expense.spoken)"),
                ]
            } else {
                amounts = totals.lines.map { line in
                    [
                        localizer("Difference") + " " + localizer.spokenMoney(line.difference, signed: true),
                        localizer("Income") + " " + localizer.spokenMoney(line.income),
                        localizer("Expense") + " " + localizer.spokenMoney(line.expense),
                    ].joined(separator: ", ")
                }
            }
            return ([String(localized: "\(count) records", bundle: .module, locale: locale)] + amounts)
                .joined(separator: ", ")
        }
    }

    #if DEBUG
        extension NativeTransactionTotals {
            static func threeCurrencies() -> Self {
                let sides: [(String, String, Currency)] = [
                    ("1234567.89", "234567.80", .eur), ("0", "150.71", .gel), ("98765.40", "100000", .usd),
                ]
                do {
                    return try .init(
                        lines: sides.map { income, expense, currency in
                            let income = try Money(income, currency: currency)
                            let expense = try Money(expense, currency: currency)
                            return .init(income: income, expense: expense, difference: try income.subtracting(expense))
                        })
                } catch {
                    preconditionFailure("transaction totals preview fixture: \(error)")
                }
            }
        }

        #Preview("Three currencies") {
            NativeTransactionSummary(count: 128, totals: NativeTransactionTotals.threeCurrencies())
                .padding(Lumen.pageMargin)
        }

        #Preview("Three currencies, AX 3") {
            NativeTransactionSummary(count: 128, totals: NativeTransactionTotals.threeCurrencies())
                .padding(Lumen.pageMargin)
                .dynamicTypeSize(.accessibility3)
        }
    #endif

    struct NativeTransactionDayHeader: View {
        let day: NativeTransactionDay
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Environment(\.locale) private var locale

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
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Lumen.secondaryInk)
            .textCase(nil)
            .accessibilityElement(children: .combine)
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
            }
            if let expense {
                Text(verbatim: expense.shown).fittedFigure().accessibilityLabel(Text(verbatim: expense.spoken))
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
            var style = Date.FormatStyle().locale(locale).weekday(.abbreviated).day().month(.abbreviated)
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
