#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeTransactionsPeriodRow: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            let now = referenceDate ?? shell.now
            if let today = ledger.financialDay(now),
                let day = NativeFinancialDay.from(shell.transactions.monthDate(referenceDate: now))
            {
                let earliest = min(
                    ledger.book?.events.map(\.dates.financialDate).min() ?? today,
                    ledger.book?.openings.map(\.date).min() ?? today)
                let latest = max(ledger.book?.events.map(\.dates.financialDate).max() ?? today, today)
                RootMonthRow(
                    identifier: "native.transactions.month", bounds: earliest...latest, today: today,
                    selected: NativeStoryMonth(containing: day), inset: 0
                ) { month in
                    guard month != NativeStoryMonth(containing: day), let date = month.displayDate(in: .current) else {
                        return
                    }
                    shell.transactions.selectMonth(date)
                }
            }
        }
    }
#endif
