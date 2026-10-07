import Testing
import VeyrandiCore

struct HistoryCutoffTests {
    @Test func cutoffBeforeTheAnchorIsOutOfRange() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let records = CostBasisRecords(position: scenario.position, lots: [lot])
        #expect(throws: DomainValidationError.outOfRange("history opening date")) {
            try scenario.evaluate(records, cutoffDay: 31, cutoffMonth: 12, year: 2025)
        }
    }
}

struct HistoryFutureRecordTests {
    /// An opening lot of 3 units and a buy of 2 units on January 20 that has no lots and no cash event in the input.
    private func recordsWithABareFutureBuy(_ scenario: HistoryScenario) throws -> CostBasisRecords {
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let buy = try scenario.trade(.buy, quantity: "2", gross: "20", day: 20)
        return CostBasisRecords(position: scenario.position, lots: [lot], trades: [buy.trade])
    }

    @Test func aFutureBuyWithoutLotsOrCashDoesNotFailAnEarlierCutoff() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let result = try scenario.evaluate(recordsWithABareFutureBuy(scenario), cutoffDay: 10)
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("3")])
    }

    @Test func theSameRecordsFailAtALaterCutoff() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let records = try recordsWithABareFutureBuy(scenario)
        #expect(throws: DomainValidationError.invalidValue("acquisition lot quantity")) {
            try scenario.evaluate(records, cutoffDay: 25)
        }
    }

    @Test func aFutureSellWithoutCashDoesNotFailAnEarlierCutoff() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let sell = try scenario.trade(.sell, quantity: "1", gross: "20", day: 20)
        let records = CostBasisRecords(position: scenario.position, lots: [lot], trades: [sell.trade])
        let early = try scenario.evaluate(records, cutoffDay: 10)
        #expect(early.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("3")])
        #expect(throws: DomainValidationError.missingReference("trade actual event")) {
            try scenario.evaluate(records, cutoffDay: 25)
        }
    }

    @Test func aFutureTradeStillNeedsItsOwnerPosition() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let other = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let stray = try other.trade(.buy, quantity: "2", gross: "20", day: 20)
        let records = CostBasisRecords(position: scenario.position, lots: [lot], trades: [stray.trade])
        #expect(throws: DomainValidationError.self) {
            try scenario.evaluate(records, cutoffDay: 10)
        }
    }
}
