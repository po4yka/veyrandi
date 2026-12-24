#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct RootMonthRow: View {
        let identifier: String
        let bounds: ClosedRange<FinancialDate>
        let today: FinancialDate
        let selected: NativeStoryMonth
        var inset: CGFloat = 16
        let select: (NativeStoryMonth) -> Void
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.nativeCurrencySession) private var currency
        @Figures private var figures
        @State private var read: (input: RootMonthResults.Input, captions: [NativeStoryMonth: String])?

        private func input(for months: [NativeStoryMonth]) -> RootMonthResults.Input? {
            guard !hidden, let read = ledger?.financialRead, let preferences = currency?.value,
                let reporting = preferences.reportingCurrency
            else { return nil }
            return .init(
                read: read, reportingCurrency: reporting, rates: preferences.activeRates, today: today,
                months: months, locale: locale, figures: figures)
        }

        private var months: [NativeStoryMonth] {
            let lower = NativeStoryMonth(containing: bounds.lowerBound)
            let upper = NativeStoryMonth(containing: bounds.upperBound)
            let first = Self.earlier(selected, lower) ? selected : lower
            var month = Self.earlier(upper, selected) ? selected : upper
            var list = [month]
            while month != first, list.count < 1_200 {
                do {
                    month = try month.previous()
                } catch {
                    break
                }
                list.append(month)
            }
            return list
        }

        private static func earlier(_ one: NativeStoryMonth, _ other: NativeStoryMonth) -> Bool {
            (one.year, one.month) < (other.year, other.month)
        }

        var body: some View {
            let months = months
            let input = input(for: months)
            let results = read?.input == input ? read?.captions : nil
            let index = months.firstIndex(of: selected) ?? 0
            let name = Self.names(in: locale)
            let title = Self.titles(in: locale)
            RootPeriodRow(
                identifier: identifier,
                items: months.enumerated().map { offset, month in
                    let result = results?[month]
                    let monthName = name(month)
                    return RootPeriodItem(
                        id: offset, name: monthName, caption: caption(month, result: result),
                        selectedCaption: Self.year(month.year, in: locale),
                        spokenLabel: [title(month), result]
                            .compactMap { $0 }.joined(separator: ", "))
                },
                selection: index,
                select: { select(months[$0]) },
                label: Text.shell("Month"),
                value: title(selected),
                subtitle: title(selected), inset: inset,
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
                            Text(verbatim: Self.year(year, in: locale))
                        }
                        .pickerStyle(.menu)
                    }
                }
            )
            .task(id: input, priority: .utility) {
                guard let input else {
                    read = nil
                    return
                }
                let captions = await offMainActor { input.captions() }
                if !Task.isCancelled { read = (input, captions) }
            }
        }

        static func names(in locale: Locale) -> (NativeStoryMonth) -> String {
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.locale = locale
            let symbols = formatter.standaloneMonthSymbols.map {
                $0.prefix(1).uppercased(with: locale) + $0.dropFirst()
            }
            return { symbols[$0.month - 1] }
        }

        static func year(_ year: Int, in locale: Locale) -> String {
            (locale.calendar.identifier == .buddhist ? year + 543 : year)
                .formatted(.number.grouping(.never).locale(locale))
        }

        static func titles(in locale: Locale) -> (NativeStoryMonth) -> String {
            let name = names(in: locale)
            guard ["ja", "ko", "vi", "zh"].contains(locale.language.languageCode?.identifier) else {
                return { "\(name($0)) \(year($0.year, in: locale))" }
            }
            let buddhist = locale.calendar.identifier == .buddhist
            let calendar = Calendar(identifier: buddhist ? .buddhist : .gregorian)
            let style = Date.FormatStyle(locale: locale, calendar: calendar).month(.wide).year()
            return { month in
                let day = FinancialDate(checkedYear: month.year, month: month.month, day: 1)
                let title =
                    day.flatMap(NativeFinancialDay.display)?.formatted(style)
                    ?? "\(year(month.year, in: locale)) \(name(month))"
                return title.prefix(1).uppercased(with: locale) + title.dropFirst()
            }
        }

        private func caption(_ month: NativeStoryMonth, result: String?) -> String? {
            let year = Self.year(month.year, in: locale)
            let text = [month.month == 12 ? year : nil, result].compactMap { $0 }
                .joined(separator: " · ")
            return text.isEmpty ? nil : text
        }
    }
#endif
