#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The count and the totals of what the list shows. Hidden mode keeps the count and shows no amount or direction.
    struct NativeTransactionSummary: View {
        let count: Int
        let totals: NativeTransactionTotals
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell("\(count) records")
                    .font(.footnote)
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
                if !hidden {
                    ForEach(totals.lines, id: \.self) { line in
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .firstTextBaseline, spacing: 20) { figures(line) }
                            VStack(alignment: .leading, spacing: 6) { figures(line) }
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

        @ViewBuilder private func figures(_ line: NativeTransactionTotals.Line) -> some View {
            figure("Difference", money: line.difference, signed: true)
            figure("Income", money: line.income).foregroundStyle(Color("OverviewPositive", bundle: .module))
            figure("Expense", money: line.expense)
        }

        private func figure(_ title: LocalizedStringKey, money: Money, signed: Bool = false) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text.shell(title).font(.caption)
                Text(verbatim: Localizer(locale: locale).money(money, signed: signed))
                    .font(.subheadline.weight(.medium)).monospacedDigit()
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
