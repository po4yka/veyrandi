#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension TransactionsRoot {
        var dayLineKey: NativeTransactionDayLine.Key? {
            guard !isSearchPresented, let book = ledger.book, let today,
                let reporting = currency?.value?.reportingCurrency
            else { return nil }
            var base = query
            base.day = nil
            guard let period = NativeTransactionDayLine.period(query: base, month: month) else { return nil }
            return .init(
                query: base, period: period, spaceID: book.spaceID, generation: book.generation, locale: locale,
                hidden: hidden, today: today, currency: reporting, rates: currency?.value?.activeRates ?? [],
                firstWeekday: (locale.calendar.firstWeekday + 5) % 7 + 1)
        }

        @ViewBuilder var dayLineRow: some View {
            @Bindable var shell = shell
            if showsEmptyMonth, let month, let today, let book = ledger.book {
                let state = NativeEmptyMonthState(period: month, today: today, events: book.events)
                NativeEmptyMonth(
                    state: state, waiting: !refreshing,
                    add: { shell.presentAdd(on: state.entry, from: "native.transactions.empty.add") },
                    importFile: { importPresented = true },
                    open: { if let date = $0.displayDate(in: .current) { shell.selectMonth(date) } }
                )
                .lumenOpenRows()
            } else if let dayLine, let key = dayLineKey, dayLine.key.canBridge(to: key),
                let line = dayLine.line, let book = ledger.book
            {
                NativeTransactionDayLineRow(
                    data: line, query: $shell.transactions.query, book: book, today: today,
                    landing: firstMark?.query == resultsKey?.query ? firstMark : nil,
                    covered: shell.sheet != nil || rowEditing, landed: { firstMark = nil }
                )
                .environment(\.amountsHidden, hidden || dayLine.key != key)
                .lumenPending(dayLine.key != key)
                .lumenOpenRows()
            }
        }

        var showsEmptyMonth: Bool {
            guard monthScoped, query.appliedFilters(amountsHidden: hidden).isEmpty, query.text.isEmpty else {
                return false
            }
            return (shownResults ?? pendingResults)?.days.isEmpty == true
        }

        func loadDayLine() async {
            guard let key = dayLineKey, let read = ledger.financialRead else {
                dayLine = nil
                return
            }
            let line = await NativeTransactionDayLine.load(key, read: read)
            guard !Task.isCancelled, dayLineKey == key else { return }
            dayLine = (key, line)
        }
    }
#endif
