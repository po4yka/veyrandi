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

struct HistoryLargeRecordSetTests {
    /// 400 days with one buy of 1 unit costing 10 and, the next day, one sell of that unit for 12.
    private typealias PairSet = (
        lots: [CostLot], trades: [Trade], events: [LedgerEvent],
        acquisitions: [EntityID<CostLot>: ScopedReference<Trade>]
    )

    private func pairs(_ scenario: HistoryScenario) throws -> PairSet {
        var lots: [CostLot] = []
        var trades: [Trade] = []
        var events: [LedgerEvent] = []
        var acquisitions: [EntityID<CostLot>: ScopedReference<Trade>] = [:]
        let anchor = try CapitalCalculationFixture.date()
        for index in 0..<400 {
            let buyDate = try anchor.adding(days: 2 * index + 1)
            let buy = try scenario.trade(.buy, quantity: "1", gross: "10", on: buyDate)
            let lot = try scenario.lot(on: buyDate, quantity: "1", cost: "10")
            let sell = try scenario.trade(.sell, quantity: "1", gross: "12", on: buyDate.adding(days: 1))
            lots.append(lot)
            trades += [buy.trade, sell.trade]
            events += [buy.event, sell.event]
            acquisitions[lot.id] = ScopedReference(spaceID: scenario.metadata.spaceID, id: buy.trade.id)
        }
        return (lots, trades, events, acquisitions)
    }

    private func records(
        _ scenario: HistoryScenario, set: PairSet, shuffled: Bool
    ) -> CostBasisRecords {
        /// 7919 is prime and does not divide 800, so this reorders without losing records.
        func mixed<T>(_ values: [T]) -> [T] {
            shuffled
                ? values.indices.sorted { ($0 * 7919) % values.count < ($1 * 7919) % values.count }.map { values[$0] }
                : values
        }
        return CostBasisRecords(
            base: CostBasisRecords(
                position: scenario.position, lots: mixed(set.lots), trades: mixed(set.trades),
                events: mixed(set.events)),
            actions: [], acquisitionTrades: set.acquisitions)
    }

    @Test func recordOrderDoesNotChangeTheResult() throws {
        let scenario = try HistoryScenario()
        let set = try pairs(scenario)
        let sorted = try scenario.evaluate(
            records(scenario, set: set, shuffled: false), cutoffDay: 28, cutoffMonth: 12, year: 2029)
        let shuffled = try scenario.evaluate(
            records(scenario, set: set, shuffled: true), cutoffDay: 28, cutoffMonth: 12, year: 2029)
        let value = try #require(sorted.value)
        #expect(value.inventory.lots.count == 400)
        #expect(value.inventory.lots.allSatisfy { $0.quantity.isZero })
        #expect(value.realized.count == 400)
        let gain = try value.realized.values.reduce(ExactRational.zero) {
            try $0.adding(#require($1.realizedGain).value)
        }
        #expect(gain == ExactRational(try ExactDecimal("800")))
        #expect(sorted.gaps.isEmpty)
        let other = try #require(shuffled.value)
        #expect(Set(other.inventory.lots) == Set(value.inventory.lots))
        #expect(other.realized == value.realized)
        #expect(shuffled.gaps == sorted.gaps)
        for result in [sorted, shuffled] {
            let references = result.context.inputs.map { $0.reference }
            #expect(Set(references).count == references.count)
        }
    }
}
