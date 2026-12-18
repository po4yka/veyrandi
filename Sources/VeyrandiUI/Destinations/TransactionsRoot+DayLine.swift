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
            if let dayLine, let key = dayLineKey, dayLine.key.canBridge(to: key, saved: ledger.justSaved),
                let line = dayLine.line, let book = ledger.book
            {
                NativeTransactionDayLineRow(data: line, query: $shell.transactions.query, book: book, today: today)
                    .environment(\.amountsHidden, hidden || dayLine.key != key)
                    .lumenPending(dayLine.key != key)
                    .lumenOpenRows()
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
