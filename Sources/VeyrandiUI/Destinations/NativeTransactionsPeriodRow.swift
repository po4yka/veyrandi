#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The month row of Transactions below the large title. The list header gives the row the margin of the title.
    /// Its bounds are the data bounds of DESIGN.md section 5: the earliest record or opening, and the later of today
    /// and the latest record.
    struct NativeTransactionsPeriodRow: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        var body: some View {
            let now = referenceDate ?? shell.now
            if let today = NativeFinancialDay.current(now),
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
                    shell.transactions.month = month.displayDate(in: .current)
                }
            }
        }
    }
#endif
