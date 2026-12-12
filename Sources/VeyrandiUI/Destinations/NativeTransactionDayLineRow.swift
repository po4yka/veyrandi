#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTransactionDayLineRow: View {
        let data: NativeTransactionDayLine
        @Binding var query: NativeTransactionQuery
        let book: LedgerBook
        let today: FinancialDate?
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Environment(\.locale) private var locale

        private var selection: Int? { data.slot(of: query.day) }
        private var quiet: Bool { hidden || figures.selected }

        var body: some View {
            LumenDayLineMark(
                line: data.line, selection: selection, hidden: hidden, kinds: colors, amount: quiet ? nil : peak
            ) { choose($0, toggles: true) }
            .accessibilityElement()
            .accessibilityLabel(Text.shell("Days of the period"))
            .accessibilityValue(Text(verbatim: spoken))
            .accessibilityAdjustableAction { direction in
                guard let next = data.line.step(from: selection, forward: direction == .increment) else { return }
                choose(next, toggles: false)
            }
            .accessibilityIdentifier("native.transactions.dayLine")
        }

        private var colors: [Color] {
            let stored = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.id, $0.color) })
            return data.categories.map { OverviewColors.category(stored[$0]) }
        }

        private var peak: String? {
            guard let slot = data.line.slots.indices.first(where: data.line.breaks), let totals = data.totals(of: slot)
            else { return nil }
            let text = totals.expense.amount.decimalValue.formatted(
                .currency(code: totals.expense.currency.code).locale(locale).precision(.fractionLength(0)))
            return (totals.expenseEstimated ? "≈\u{00A0}" : "") + text
        }

        private func name(_ dates: FinancialDateRange) -> String {
            let text = NativeTransactionDayText(locale: locale)
            guard dates.start != dates.end, let from = NativeFinancialDay.display(dates.start),
                let until = NativeFinancialDay.display(dates.end)
            else { return text.label(dates.start, today: today) }
            return (from..<until).formatted(.interval.day().month(.abbreviated).locale(locale))
        }

        private var spoken: String {
            let localizer = Localizer(locale: locale)
            guard let slot = selection, let dates = data.dates(of: slot) else {
                let count = data.line.marked
                return data.line.weeks
                    ? localizer("\(count) weeks with records") : localizer("\(count) days with records")
            }
            var parts = [name(dates), localizer("\(data.line.slots[slot].records) records")]
            guard !quiet else { return parts.joined(separator: ", ") }
            if let totals = data.totals(of: slot) {
                let expense = OverviewPresentation.spoken(
                    totals.expense, estimated: totals.expenseEstimated, locale: locale)
                let income = OverviewPresentation.spoken(
                    totals.income, estimated: totals.incomeEstimated, locale: locale)
                parts += [localizer("Expense") + " " + expense, localizer("Income") + " " + income]
            } else {
                parts.append(localizer("Incomplete"))
            }
            return parts.joined(separator: ", ")
        }

        private func choose(_ slot: Int, toggles: Bool) {
            guard let dates = data.dates(of: slot) else { return }
            if data.line.weeks {
                query.day = nil
                query.start = dates.start
                query.end = dates.end
            } else {
                query.day = toggles && query.day == dates.start ? nil : dates.start
            }
        }
    }
#endif
