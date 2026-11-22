#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The month stepper of Transactions beside the space Menu. It stops at the data bounds of DESIGN.md section 5:
    /// the earliest record or opening, and the later of today and the latest record.
    struct NativeTransactionsMonthStepper: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate

        private var monthDate: Date { shell.transactions.monthDate(referenceDate: referenceDate) }

        var body: some View {
            NativeRootPeriodStepper(
                identifier: "native.transactions.month", canStepBack: canMove(-1), canStepForward: canMove(1),
                step: move
            ) {
                Text(verbatim: OverviewPresentation.monthLabel(monthDate, locale: locale))
                    .accessibilityIdentifier("native.transactions.month")
            }
        }

        private func move(_ delta: Int) {
            guard canMove(delta) else { return }
            shell.transactions.month = OverviewPresentation.adjacentMonth(to: monthDate, step: delta)
        }

        private func canMove(_ delta: Int) -> Bool {
            guard let next = OverviewPresentation.adjacentMonth(to: monthDate, step: delta),
                let period = OverviewPresentation.month(containing: next),
                let today = NativeFinancialDay.current(referenceDate)
            else { return false }
            let earliest = min(
                ledger.book?.events.map(\.dates.financialDate).min() ?? today,
                ledger.book?.openings.map(\.date).min() ?? today)
            let latest = max(ledger.book?.events.map(\.dates.financialDate).max() ?? today, today)
            return period.end >= earliest && period.start <= latest
        }
    }
#endif
