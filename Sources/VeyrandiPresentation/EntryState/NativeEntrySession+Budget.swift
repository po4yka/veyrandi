package import VeyrandiApplication
package import VeyrandiCore

extension NativeEntrySession {
    package var financialBasis: CalculationReadBasis? { ledger.financialRead?.basis }

    package func budgetProjection(
        today: FinancialDate, rates: [ExchangeRateBasis], basis: CalculationReadBasis?
    ) -> NativeEntryBudgetProjection? {
        guard let read = ledger.financialRead, read.basis == basis else { return nil }
        return NativeEntryBudgetProjection(
            read: read, today: today, rates: rates, deviceID: ledger.deviceID, instant: ledger.instant(nil))
    }
}
