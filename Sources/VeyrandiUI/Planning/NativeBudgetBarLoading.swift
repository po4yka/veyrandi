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
        @Figures private var figures

        private struct Key: Hashable {
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
            let lifeTime: NativeLifeTime?
        }

        func body(content: Content) -> some View {
            let rates = currency?.value?.activeRates ?? []
            let key = Key(
                basis: ledger.financialRead?.basis, today: today, rates: rates, lifeTime: figures.measure { $0 })
            return content.task(id: key) {
                await reload()
            }
        }

        private func reload() async {
            guard let read = ledger.financialRead, let today else {
                bars = [:]
                return
            }
            let rates = currency?.value?.activeRates ?? []
            let lifeTime = figures.measure { $0 }
            let result = await offMainActor {
                NativeBudgetBarShares.rows(read: read, today: today, rates: rates, lifeTime: lifeTime)
            }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis { bars = result }
        }
    }
#endif
