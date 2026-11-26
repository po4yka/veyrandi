#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct RootMonthRow: View {
        let identifier: String
        let bounds: ClosedRange<FinancialDate>
        let today: FinancialDate
        let selected: NativeStoryMonth
        var inset: CGFloat = 16
        let select: (NativeStoryMonth) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @State private var read: (input: RootMonthResults.Input, captions: [NativeStoryMonth: String])?

        private var results: [NativeStoryMonth: String] {
            guard let read, read.input == input else { return [:] }
            return read.captions
        }

        private var input: RootMonthResults.Input? {
            guard let read = ledger.financialRead, let preferences = currency?.value,
                let reporting = preferences.reportingCurrency
            else { return nil }
            return .init(
                read: read, reportingCurrency: reporting, rates: preferences.activeRates, today: today,
                months: months, locale: locale)
        }

        private var months: [NativeStoryMonth] {
            let lower = NativeStoryMonth(containing: bounds.lowerBound)
            let upper = NativeStoryMonth(containing: bounds.upperBound)
            let first = Self.earlier(selected, lower) ? selected : lower
            var month = Self.earlier(upper, selected) ? selected : upper
            var list = [month]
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
            if selected { return year }
            let text = [month.month == 12 ? year : nil, hidden ? nil : results[month]].compactMap { $0 }
                .joined(separator: " · ")
            return text.isEmpty ? nil : text
        }
    }
#endif
