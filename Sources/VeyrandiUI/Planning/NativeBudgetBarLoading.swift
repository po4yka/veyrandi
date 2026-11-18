#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The bar shares of the expense-limit budgets of a read, by budget.
    typealias NativeBudgetBars = [EntityID<Budget>: NativeBudgetBarShares]

    extension View {
        /// Fills `bars` with the bar shares of the current period of every expense-limit budget, for the budget rows
        /// of Planning and of the Overview Budgets block. The shares are evaluated once for each read basis and day.
        /// A cash-assignment budget has no entry, so its row keeps the name only.
        func budgetBars(_ bars: Binding<NativeBudgetBars>, today: FinancialDate?) -> some View {
            modifier(NativeBudgetBarLoader(bars: bars, today: today))
        }
    }

    /// Evaluates the budgets off the main actor and drops a stale result: a newer read basis or day cancels the
    /// task of the older one, and a result whose basis is no longer the read of the ledger is not shown.
    private struct NativeBudgetBarLoader: ViewModifier {
        @Binding var bars: NativeBudgetBars
        let today: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency

        private struct Key: Hashable {
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
        }

        func body(content: Content) -> some View {
            let rates = currency?.value?.activeRates ?? []
            return content.task(id: Key(basis: ledger.financialRead?.basis, today: today, rates: rates)) {
                await reload()
            }
        }

        private func reload() async {
            guard let read = ledger.financialRead, let today else {
                bars = [:]
                return
            }
            let rates = currency?.value?.activeRates ?? []
            let task = Task.detached(priority: .userInitiated) {
                NativeBudgetBarShares.rows(read: read, today: today, rates: rates)
            }
            let result = await withTaskCancellationHandler {
                await task.value
            } onCancel: {
                task.cancel()
            }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis { bars = result }
        }
    }
#endif
