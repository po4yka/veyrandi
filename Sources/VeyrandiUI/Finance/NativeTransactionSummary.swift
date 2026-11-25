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
                    // Two tiles stand side by side while each line of each tile fits. More tiles, an accessibility
                    // text size, or a line that does not fit stacks them.
                    let stack = VStack(spacing: Lumen.cardGap) { tiles(sideBySide: false) }
                        .fixedSize(horizontal: false, vertical: true)
                    if totals.lines.count > 2 || textSize.isAccessibilitySize {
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

        /// A tile that stands beside another one keeps each part on one line and takes no less than the width of
        /// its lines, so the pair reports its full width and no value is cut.
        private func tile(_ line: NativeTransactionTotals.Line, sideBySide: Bool) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenMoneyText(money: line.difference, signed: true)
                if sideBySide {
                    ZStack(alignment: .leading) {
                        parts(line, stacked: false).fixedSize().hidden().accessibilityHidden(true)
                        parts(line, stacked: false)
                    }
                } else {
                    // Both parts keep one layout: each on one line, or each as a label above its value.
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
                part("Income", money: line.income, stacked: stacked)
                part("Expense", money: line.expense, stacked: stacked)
            }
            .font(.footnote).lineLimit(1)
        }

        @ViewBuilder
        private func part(_ title: LocalizedStringKey, money: Money, stacked: Bool) -> some View {
            let label = Text.shell(title).foregroundStyle(Lumen.secondaryInk)
            let value = Text(verbatim: Localizer(locale: locale).money(money, signed: false)).monospacedDigit()
            if stacked {
                label
                // A figure wider than the tile continues on the next line; no figure is cut.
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

    #if DEBUG
        extension NativeTransactionTotals {
            /// The totals of a preview or a render check.
            init(lines: [Line]) { self.lines = lines }

            /// Three currencies with long figures: the tiles stack, and each line must fit.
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
