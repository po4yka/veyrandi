import Testing
import VeyrandiCore

struct HistoryAcquisitionRuleTests {
    /// A buy of three units on January 5 with gross 100 and fee 1, and one lot per unit with the given costs.
    private func records(
        _ scenario: HistoryScenario, costs: [String?], tradeMetadata: RecordMetadata? = nil
    ) throws -> CostBasisRecords {
        let buy = try scenario.trade(.buy, quantity: "3", gross: "100", fees: "1", day: 5, metadata: tradeMetadata)
        let lots = try costs.map { try scenario.lot(day: 5, quantity: "1", cost: $0) }
        let reference = ScopedReference(spaceID: scenario.metadata.spaceID, id: buy.trade.id)
        return CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: lots, trades: [buy.trade], events: [buy.event]),
            actions: [], acquisitionTrades: Dictionary(uniqueKeysWithValues: lots.map { ($0.id, reference) }))
    }

    @Test func activeLotOfATrashedBuyTradeIsRejected() throws {
        let scenario = try HistoryScenario(quantity: "0", cost: nil)
        let records = try records(scenario, costs: ["30", "30", "41"], tradeMetadata: scenario.trashed())
        #expect(throws: DomainValidationError.invalidValue("lot of a trashed acquisition trade")) {
            try scenario.evaluate(records)
        }
    }

    @Test func knownLotCostsAboveTheTradeTotalFailWhileOneCostIsUnknown() throws {
        let scenario = try HistoryScenario(quantity: "0", cost: nil)
        let records = try records(scenario, costs: ["70", "40", nil])
        #expect(throws: DomainValidationError.invalidValue("acquisition fee basis")) {
            try scenario.evaluate(records)
        }
    }

    @Test func knownLotCostsWithinTheTradeTotalPassWithAGap() throws {
        let scenario = try HistoryScenario(quantity: "0", cost: nil)
        let result = try scenario.evaluate(records(scenario, costs: ["50", "20", nil]))
        #expect(result.value?.inventory.lots.count == 3)
        #expect(result.gaps.contains("unknown retained cost basis"))
    }

    @Test func knownLotCostsEqualToTheTradeTotalPass() throws {
        let scenario = try HistoryScenario(quantity: "0", cost: nil)
        let result = try scenario.evaluate(records(scenario, costs: ["50", "30", "21"]))
        #expect(result.value?.inventory.lots.count == 3)
        #expect(result.gaps.isEmpty)
    }

    @Test func allKnownLotCostsThatDifferFromTheTradeTotalFail() throws {
        let scenario = try HistoryScenario(quantity: "0", cost: nil)
        let records = try records(scenario, costs: ["50", "30", "20"])
        #expect(throws: DomainValidationError.invalidValue("acquisition fee basis")) {
            try scenario.evaluate(records)
        }
    }
}
