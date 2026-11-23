#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The count of what the list shows, and one tile for each currency: the net result first, then the income and
    /// the expense. Hidden mode keeps the count and shows no tile.
    struct NativeTransactionSummary: View {
        let count: Int
        let totals: NativeTransactionTotals
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell("\(count) records")
                    .font(.footnote)
                    .foregroundStyle(Lumen.secondaryInk)
                if !hidden {
                    // Two tiles stand side by side. More tiles, or an accessibility text size, stack them.
                    let layout =
                        totals.lines.count > 2 || textSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: Lumen.cardGap))
                        : AnyLayout(HStackLayout(spacing: Lumen.cardGap))
                    layout {
                        ForEach(totals.lines, id: \.self) { tile($0) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text.shell("Matching record summary"))
            .accessibilityValue(spokenValue)
            .accessibilityIdentifier("native.transactions.summary")
        }

        private func tile(_ line: NativeTransactionTotals.Line) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenMoneyText(money: line.difference, signed: true)
                VStack(alignment: .leading, spacing: 2) {
                    part("Income", money: line.income)
                    part("Expense", money: line.expense)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lumenCard(padding: 14, hue: line.difference.amount.decimalValue < 0 ? Lumen.overspend : Lumen.income)
        }

        private func part(_ title: LocalizedStringKey, money: Money) -> some View {
            let label = Text.shell(title).foregroundStyle(Lumen.secondaryInk)
            let value = Text(verbatim: Localizer(locale: locale).money(money, signed: false)).monospacedDigit()
            return ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    label
                    Spacer(minLength: 4)
                    value
                }
                VStack(alignment: .leading, spacing: 0) {
                    label
                    value
                }
            }
            .font(.footnote).lineLimit(1)
        }

        private var spokenValue: String {
            let localizer = Localizer(locale: locale)
            let amounts =
                hidden
                ? []
                : totals.lines.map { line in
                    [
                        localizer("Difference") + " " + localizer.spokenMoney(line.difference, signed: true),
                        localizer("Income") + " " + localizer.spokenMoney(line.income),
                        localizer("Expense") + " " + localizer.spokenMoney(line.expense),
                    ].joined(separator: ", ")
                }
            return ([String(localized: "\(count) records", bundle: .module, locale: locale)] + amounts)
                .joined(separator: ", ")
        }
    }

    /// `Today · Thu 24 Sep` and the income and expense of the day. A year shows only outside the current year.
    struct NativeTransactionDayHeader: View {
        let day: NativeTransactionDay
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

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
