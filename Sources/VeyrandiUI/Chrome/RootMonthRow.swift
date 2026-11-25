#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The period row of a root whose period is a month: Overview and Transactions. It lists the months inside the
    /// data bounds of DESIGN.md section 5, from the month of the latest bound to the month of the earliest bound.
    struct RootMonthRow: View {
        let identifier: String
        /// The earliest record or opening, and the later of today and the latest record.
        let bounds: ClosedRange<FinancialDate>
        let today: FinancialDate
        let selected: NativeStoryMonth
        /// The distance from the leading edge of the row to the leading edge of the large title.
        var inset: CGFloat = 16
        let select: (NativeStoryMonth) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        /// The net result of a month in the reporting currency, with the input that it came from. A month with no
        /// complete result has no entry.
        @State private var read: (input: RootMonthResults.Input, captions: [NativeStoryMonth: String])?

        /// The results of the current input only: an earlier currency or book version shows no result.
        private var results: [NativeStoryMonth: String] {
            guard let read, read.input == input else { return [:] }
            return read.captions
        }

        /// The inputs of the results. A new book version, currency, rate, day, or language reads them again.
        private var input: RootMonthResults.Input? {
            guard let read = ledger.financialRead, let preferences = currency?.value,
                let reporting = preferences.reportingCurrency
            else { return nil }
            return .init(
                read: read, reportingCurrency: reporting, rates: preferences.activeRates, today: today,
                months: months, locale: locale)
        }

        private var months: [NativeStoryMonth] {
            // The selected month is in the list also when a deleted record moved the bounds past it.
            let lower = NativeStoryMonth(containing: bounds.lowerBound)
            let upper = NativeStoryMonth(containing: bounds.upperBound)
            let first = Self.earlier(selected, lower) ? selected : lower
            var month = Self.earlier(upper, selected) ? selected : upper
            var list = [month]
            // The limit stops a loop on bounds that no book can have: 100 years.
            while month != first, list.count < 1_200, let previous = try? month.previous() {
                month = previous
                list.append(month)
            }
            return list
        }

        private static func earlier(_ one: NativeStoryMonth, _ other: NativeStoryMonth) -> Bool {
            (one.year, one.month) < (other.year, other.month)
        }

        var body: some View {
            let months = months
            let index = months.firstIndex(of: selected) ?? 0
            let name = names
            RootPeriodRow(
                identifier: identifier,
                items: months.enumerated().map { offset, month in
                    RootPeriodItem(
                        id: offset, name: name(month), caption: caption(month, selected: false),
                        selectedCaption: caption(month, selected: true),
                        spokenLabel: ["\(name(month)) \(month.year)", hidden ? nil : results[month]]
                            .compactMap { $0 }.joined(separator: ", "))
                },
                selection: index,
                select: { select(months[$0]) },
                label: Text.shell("Month"),
                value: "\(name(selected)) \(selected.year)",
                subtitle: "\(name(selected)) \(selected.year)", inset: inset,
                choices: {
                    let current = NativeStoryMonth(containing: today)
                    Button {
                        select(current)
                    } label: {
                        Label {
                            Text.shell("Current month")
                        } icon: {
                            Image(systemName: "calendar")
                        }
                    }
                    .disabled(selected == current || !months.contains(current))
                    ForEach(Array(Set(months.map(\.year))).sorted(by: >), id: \.self) { year in
                        Picker(selection: Binding(get: { selected }, set: { select($0) })) {
                            ForEach(months.filter { $0.year == year }, id: \.self) { month in
                                Text(verbatim: name(month)).tag(month)
                            }
                        } label: {
                            Text(verbatim: String(year))
                        }
                        .pickerStyle(.menu)
                    }
                }
            )
            .task(id: input) {
                guard let input else {
                    read = nil
                    return
                }
                let calculation = Task.detached(priority: .utility) { input.captions() }
                let captions = await withTaskCancellationHandler {
                    await calculation.value
                } onCancel: {
                    calculation.cancel()
                }
                if !Task.isCancelled { read = (input, captions) }
            }
        }

        /// The standalone month names with a capital first letter: a name starts the row as a heading. The body
        /// reads them one time.
        private var names: (NativeStoryMonth) -> String {
            let formatter = DateFormatter()
            formatter.locale = locale
            let symbols = formatter.standaloneMonthSymbols.map {
                $0.prefix(1).uppercased(with: locale) + $0.dropFirst()
            }
            return { symbols[$0.month - 1] }
        }

        private func caption(_ month: NativeStoryMonth, selected: Bool) -> String? {
            let year = String(month.year)
            // December is the last month of its year in this order, so it carries the year.
            if selected { return year }
            let text = [month.month == 12 ? year : nil, hidden ? nil : results[month]].compactMap { $0 }
                .joined(separator: " · ")
            return text.isEmpty ? nil : text
        }
    }
#endif
