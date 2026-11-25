#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    typealias NativeBudgetBars = [EntityID<Budget>: NativeBudgetBarShares]

    extension View {
        func budgetBars(_ bars: Binding<NativeBudgetBars>, today: FinancialDate?) -> some View {
            modifier(NativeBudgetBarLoader(bars: bars, today: today))
        }
    }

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
