import Testing
import VeyrandiCore

struct HistoryCurrencyTests {
    private func records(_ scenario: HistoryScenario, lots: [CostLot]) -> CostBasisRecords {
        CostBasisRecords(position: scenario.position, lots: lots)
    }

    @Test(arguments: [true, false])
    func trashedLotInAnotherCurrencyDoesNotChooseTheCurrency(trashedFirst: Bool) throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let stray = try scenario.lot(quantity: "3", cost: "90", currency: .eur, metadata: scenario.trashed())
        let live = try scenario.lot(quantity: "3", cost: "100")
        let result = try scenario.evaluate(records(scenario, lots: trashedFirst ? [stray, live] : [live, stray]))
        #expect(result.value?.inventory.currency == .usd)
        #expect(
            result.value?.inventory.lots.map(\.cost) == [try MoneyCalculations.quantity(Money("100", currency: .usd))])
    }

    @Test func liveLotsInTwoCurrenciesFail() throws {
        let scenario = try HistoryScenario(quantity: "6", cost: nil)
        let dollars = try scenario.lot(quantity: "3", cost: "100")
        let euros = try scenario.lot(quantity: "3", cost: "90", currency: .eur)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try scenario.evaluate(records(scenario, lots: [dollars, euros]))
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try scenario.evaluate(records(scenario, lots: [euros, dollars]))
        }
    }

    @Test func positionCostCurrencyMustMatchTheLots() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let euros = try scenario.lot(quantity: "3", cost: "90", currency: .eur)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try scenario.evaluate(records(scenario, lots: [euros]))
        }
    }
}
