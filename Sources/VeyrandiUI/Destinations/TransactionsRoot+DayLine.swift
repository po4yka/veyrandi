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
            if let state = emptyMonth {
                NativeEmptyMonth(
                    state: state, waiting: !refreshing && state.records > 0,
                    add: { shell.presentAdd(on: state.entry, from: "native.transactions.empty.add") },
                    importFile: { importPresented = true },
                    open: { if let date = $0.displayDate(in: .current) { shell.selectMonth(date) } }
                )
                .frame(maxWidth: besideRecordPane ? NativeReadableColumn.pageWidth - 40 : .infinity)
                .frame(maxWidth: .infinity)
                .lumenOpenRows()
            } else if let line = bridgedDayLine, let book = ledger.book {
                NativeTransactionDayLineRow(
                    data: line, query: $shell.transactions.query, book: book, today: today,
                    landing: firstMark?.query == resultsKey?.query ? firstMark : nil,
                    covered: shell.sheet != nil || rowEditing, landed: { firstMark = nil }
                )
                .environment(\.amountsHidden, hidden || dayLine?.key != dayLineKey)
                .lumenPending(dayLine?.key != dayLineKey)
                .lumenOpenRows()
            }
        }

        private var bridgedDayLine: NativeTransactionDayLine? {
            guard let dayLine, let key = dayLineKey, dayLine.key.canBridge(to: key) else { return nil }
            return dayLine.line
        }

        private var emptyMonth: NativeEmptyMonthState? {
            guard showsEmptyMonth, let month, let today, let book = ledger.book else { return nil }
            let state = NativeEmptyMonthState(period: month, today: today, events: book.events)
            return state.records > 0 && !refreshing && bridgedDayLine != nil ? nil : state
        }

        var showsEmptyMonth: Bool {
            shell.transactions.showsWholeMonth(month, amountsHidden: hidden)
                && (shownResults ?? pendingResults)?.days.isEmpty == true
        }

        func updateFirstMark(to results: NativeTransactionResults?, of book: LedgerBook, key: ResultsKey, saved: Bool) {
            let mark = NativeFirstMark(
                query: key.query, before: memo?.results, after: results, today: key.today, events: book.events)
            if saved, let mark, key.generation != arrival {
                firstMark = mark
            } else if results?.only?.id != firstMark?.record {
                firstMark = nil
            }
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
