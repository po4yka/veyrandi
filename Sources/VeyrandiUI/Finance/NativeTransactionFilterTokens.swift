#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One removable token for each applied filter, then Clear. The label reopens the choices of that filter.
    struct NativeTransactionFilterTokens: View {
        @Binding var query: NativeTransactionQuery
        let book: LedgerBook
        let openFilters: () -> Void
        let openCalendar: () -> Void
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    monthStepper
                    ForEach(query.appliedFilters(amountsHidden: hidden)) { token($0) }
                    Button {
                        query = NativeTransactionQuery()
                    } label: {
                        Text.shell("Clear")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityLabel(Text.shell("Clear search and filters"))
                    .accessibilityIdentifier("native.transactions.clear")
                }
            }
            .scrollIndicators(.hidden)
            .accessibilityIdentifier("native.transactions.tokens")
        }

        /// The date filter steps to the whole month before or after.
        @ViewBuilder private var monthStepper: some View {
            if let start = query.start, let end = query.end,
                let range = try? FinancialDateRange(start: start, end: end)
            {
                HStack(spacing: 0) {
                    step(range, by: -1, symbol: "chevron.backward", label: "Previous month", identifier: "previous")
                    if NativeMonthStep.isWholeMonth(range), let first = NativeFinancialDay.display(range.start) {
                        Text(first, format: .dateTime.locale(locale).month(.wide).year()).lineLimit(1)
                            .accessibilityIdentifier("native.transactions.month")
                    }
                    step(range, by: 1, symbol: "chevron.forward", label: "Next month", identifier: "next")
                }
                .buttonStyle(.plain)
                .background(Capsule().fill(Color.accentColor.opacity(0.14)))
            }
        }

        private func step(
            _ range: FinancialDateRange, by months: Int, symbol: String, label: LocalizedStringKey, identifier: String
        ) -> some View {
            Button {
                guard let next = try? NativeMonthStep.step(range, by: months) else { return }
                query.start = next.start; query.end = next.end
            } label: {
                Image(systemName: symbol).font(.caption.weight(.semibold)).frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel(Text.shell(label))
            .accessibilityIdentifier("native.transactions.month." + identifier)
        }

        private func token(_ filter: NativeTransactionQuery.Filter) -> some View {
            let text = NativeTransactionTokenText(
                book: book, locale: locale, today: NativeFinancialDay.current(referenceDate))
            let value = text.value(filter, in: query)
            let label = text.title(filter) + ": " + value
            return HStack(spacing: 0) {
                Button {
                    if filter == .day { openCalendar() } else { openFilters() }
                } label: {
                    Text(verbatim: value).lineLimit(1).padding(.leading, 12)
                }
                .accessibilityLabel(Text(verbatim: label))
                .accessibilityIdentifier("native.transactions.token.\(filter.rawValue)")
                Button {
                    query.remove(filter)
                } label: {
                    Image(systemName: "xmark").font(.caption2.weight(.semibold))
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel(Text.shell("Remove filter \(label)"))
                .accessibilityIdentifier("native.transactions.token.\(filter.rawValue).remove")
            }
            .buttonStyle(.plain)
            .frame(minHeight: 44)
            .background(Capsule().fill(Color.accentColor.opacity(0.14)))
        }
    }

    /// The words of an applied filter. A deleted reference shows Unavailable; the filter can still be removed.
    struct NativeTransactionTokenText {
        let book: LedgerBook
        let locale: Locale
        /// The day that the list calls Today: the reference day of the example data when one is set.
        var today: FinancialDate? = NativeFinancialDay.current()
        private var localizer: Localizer { Localizer(locale: locale) }

        func title(_ filter: NativeTransactionQuery.Filter) -> String {
            switch filter {
            case .account: localizer("Account")
            case .purpose: localizer("Record type")
            case .category: localizer("Category")
            case .currency: localizer("Currency")
            case .tag: localizer("Tag")
            case .payee: localizer("Payee")
            case .date: localizer("Date")
            case .amount: localizer("Amount")
            case .state: localizer("State")
            case .day: localizer("Day")
            }
        }

        func value(_ filter: NativeTransactionQuery.Filter, in query: NativeTransactionQuery) -> String {
            let values: [NativeTransactionQuery.Filter: String?] = [
                .account: accountName(query.account),
                .purpose: query.purpose.map { localizer(String.LocalizationValue($0.nativeTitle)) },
                .category: book.catalog.categories.first { $0.id == query.category?.id }?.name,
                .currency: query.currency?.code,
                .tag: book.catalog.tags.first { $0.id == query.tag?.id }?.name,
                .payee: book.catalog.counterparties.first { $0.id == query.payee?.id }?.name,
                .date: dates(query),
                .amount: amounts(query),
                .state: query.state.map(stateTitle),
                .day: query.day.map {
                    NativeTransactionDayText(locale: locale).label($0, today: today)
                },
            ]
            return values[filter].flatMap { $0 } ?? localizer("Unavailable")
        }

        func stateTitle(_ state: NativeTransactionQuery.State) -> String {
            switch state {
            case .recorded: localizer("Recorded")
            case .future: localizer("Dated after today")
            case .draft: localizer("Draft")
            case .planned: localizer(key: "transactions.state.planned", "Planned")
            }
        }

        private func accountName(_ reference: ScopedReference<AccountUnit>?) -> String? {
            guard let unit = book.units.first(where: { $0.id == reference?.id }) else { return nil }
            let name = book.accounts.first { $0.id == unit.account.id }?.name ?? unit.currency.code
            return "\(name) · \(unit.currency.code)"
        }

        private func dates(_ query: NativeTransactionQuery) -> String {
            let days = [query.start, query.end].compactMap { $0.flatMap(NativeFinancialDay.display) }
            return days.map { $0.formatted(.dateTime.locale(locale).year().month().day()) }.joined(separator: " – ")
        }

        private func amounts(_ query: NativeTransactionQuery) -> String {
            [
                query.minimumAmount.map { "≥ " + localizer.money($0) },
                query.maximumAmount.map { "≤ " + localizer.money($0) },
            ].compactMap { $0 }.joined(separator: " · ")
        }
    }
#endif
