#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTransactionSummary: View {
        let count: Int
        let totals: NativeTransactionTotals
        var days: [NativeTransactionDay] = []
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.lifeTimeUnit) private var lifeTimeUnit
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private struct LifeLine {
            let income: NativeLifeTimeValue
            let expense: NativeLifeTimeValue
            let difference: NativeLifeTimeValue
        }

        private var life: LifeLine? {
            guard lifeTimeUnit, let lifeTime, !days.isEmpty else { return nil }
            var income = ExactRational.zero
            var expense = ExactRational.zero
            for day in days {
                for part in day.totals.lines {
                    guard let earned = lifeTime.value(of: part.income, on: day.date)?.hours,
                        let spent = lifeTime.value(of: part.expense, on: day.date)?.hours,
                        let nextIncome = try? income.adding(earned), let nextExpense = try? expense.adding(spent)
                    else { return nil }
                    income = nextIncome
                    expense = nextExpense
                }
            }
            guard let difference = try? income.subtracting(expense),
                let earned = try? NativeLifeTimeValue(hours: income),
                let spent = try? NativeLifeTimeValue(hours: expense),
                let net = try? NativeLifeTimeValue(hours: difference)
            else { return nil }
            return LifeLine(income: earned, expense: spent, difference: net)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell("\(count) records")
                    .font(.footnote)
                    .foregroundStyle(Lumen.secondaryInk)
                if !hidden {
                    let stack = VStack(spacing: Lumen.cardGap) { tiles(sideBySide: false) }
                        .fixedSize(horizontal: false, vertical: true)
                    if let life {
                        timeTile(life)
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
            let localizer = Localizer(locale: locale)
            return VStack(alignment: .leading, spacing: 8) {
                LumenTimeText(value: time.difference)
                VStack(alignment: .leading, spacing: 2) {
                    part("Income", text: localizer.lifeTime(time.income), stacked: false)
                    part("Expense", text: localizer.lifeTime(time.expense), stacked: false)
                }
                .font(.footnote).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lumenCard(padding: 14, hue: time.difference.hours.isNegative ? Lumen.overspend : Lumen.income)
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
                        parts(line, stacked: false)
                        parts(line, stacked: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lumenCard(padding: 14, hue: line.difference.amount.decimalValue < 0 ? Lumen.overspend : Lumen.income)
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
                value.lineLimit(nil).fixedSize(horizontal: false, vertical: true)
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
                    localizer("Difference, \(localizer.lifeTimeLong(time.difference, signed: true))"),
                    localizer("Income, equivalent of \(localizer.lifeTimeLong(time.income))"),
                    localizer("Expense, \(localizer.lifeTimeLong(time.expense))"),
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
            init(lines: [Line]) { self.lines = lines }

            static func threeCurrencies() throws -> Self {
                let sides: [(String, String, Currency)] = [
                    ("1234567.89", "234567.80", .eur), ("0", "150.71", .gel), ("98765.40", "100000", .usd),
                ]
                return try .init(
                    lines: sides.map { income, expense, currency in
                        let income = try Money(income, currency: currency)
                        let expense = try Money(expense, currency: currency)
                        return .init(income: income, expense: expense, difference: try income.subtracting(expense))
                    })
            }
        }

        #Preview("Three currencies") {
            if let totals = try? NativeTransactionTotals.threeCurrencies() {
                NativeTransactionSummary(count: 128, totals: totals).padding(Lumen.pageMargin)
            }
        }

        #Preview("Three currencies, AX 3") {
            if let totals = try? NativeTransactionTotals.threeCurrencies() {
                NativeTransactionSummary(count: 128, totals: totals).padding(Lumen.pageMargin)
                    .dynamicTypeSize(.accessibility3)
            }
        }
    #endif

    struct NativeTransactionDayHeader: View {
        let day: NativeTransactionDay
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.lifeTimeUnit) private var lifeTimeUnit
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.locale) private var locale

        private var life: (income: NativeLifeTimeValue?, expense: NativeLifeTimeValue?)? {
            guard lifeTimeUnit, let lifeTime else { return nil }
            var income = ExactRational.zero
            var expense = ExactRational.zero
            for line in day.totals.lines {
                guard let earned = lifeTime.value(of: line.income, on: day.date)?.hours,
                    let spent = lifeTime.value(of: line.expense, on: day.date)?.hours,
                    let nextIncome = try? income.adding(earned), let nextExpense = try? expense.adding(spent)
                else { return nil }
                income = nextIncome
                expense = nextExpense
            }
            return (
                income.isZero ? nil : try? NativeLifeTimeValue(hours: income),
                expense.isZero ? nil : try? NativeLifeTimeValue(hours: expense)
            )
        }

        var body: some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: NativeTransactionDayText(locale: locale).label(day.date, today: today))
                    Spacer(minLength: 12)
                    total
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: NativeTransactionDayText(locale: locale).label(day.date, today: today))
                    total
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Lumen.secondaryInk)
            .textCase(nil)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.transactions.day.\(day.date.year)-\(day.date.month)-\(day.date.day)")
        }

        @ViewBuilder private var total: some View {
            if !hidden {
                let localizer = Localizer(locale: locale)
                if let life {
                    HStack(spacing: 8) {
                        if let income = life.income {
                            let text = localizer.lifeTimeRow(income, cost: false, equivalent: true)
                            Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                                .foregroundStyle(Color("OverviewPositive", bundle: .module))
                        }
                        if let expense = life.expense {
                            let text = localizer.lifeTimeRow(expense, cost: true, equivalent: false)
                            Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                        }
                    }
                    .monospacedDigit()
                } else {
                    VStack(alignment: .trailing, spacing: 2) {
                        ForEach(day.totals.lines, id: \.self) { line in
                            HStack(spacing: 8) {
                                if !line.income.isZero {
                                    Text(verbatim: localizer.money(line.income, signed: true))
                                        .foregroundStyle(Color("OverviewPositive", bundle: .module))
                                }
                                if !line.expense.isZero, let spent = try? line.expense.negated() {
                                    Text(verbatim: localizer.money(spent, signed: true))
                                }
                            }
                        }
                    }
                    .monospacedDigit()
                }
            }
        }
    }

    struct NativeTransactionDayText {
        let locale: Locale

        func label(_ date: FinancialDate, today: FinancialDate?) -> String {
            guard let shown = NativeFinancialDay.display(date) else { return Localizer(locale: locale)("Unavailable") }
            var style = Date.FormatStyle().locale(locale).weekday(.abbreviated).day().month(.abbreviated)
            if let today, today.year != date.year { style = style.year() }
            let text = shown.formatted(style)
            let localizer = Localizer(locale: locale)
            if date == today { return localizer("Today") + " · " + text }
            if let today, let yesterday = try? today.adding(days: -1), date == yesterday {
                return localizer("Yesterday") + " · " + text
            }
            return text
        }
    }
#endif
