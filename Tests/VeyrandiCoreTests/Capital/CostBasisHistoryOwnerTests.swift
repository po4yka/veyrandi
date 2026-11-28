import Testing
import VeyrandiCore

struct CostBasisHistoryOwnerTests {
    private func otherPosition(_ scenario: HistoryScenario) throws -> ScopedReference<AssetPosition> {
        let other = try AssetPosition(
            metadata: scenario.metadata, asset: scenario.position.asset,
            basis: PositionBasis(
                quantity: ExactDecimal("0"), cost: nil, asOf: CapitalCalculationFixture.date(), costPolicy: .fifo))
        return .init(spaceID: scenario.metadata.spaceID, id: other.id)
    }

    @Test func lotOfAnotherPositionIsRejected() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let stray = try CostLot(
            metadata: scenario.metadata, position: otherPosition(scenario),
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("90", currency: .usd)))
        #expect(throws: DomainValidationError.missingReference("history lot owner")) {
            try scenario.evaluate(CostBasisRecords(position: scenario.position, lots: [stray]))
        }
    }

    @Test func tradeOfAnotherPositionIsRejected() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let made = try scenario.trade(.buy, quantity: "1", gross: "10")
        let stray = try Trade(
            metadata: scenario.metadata, position: otherPosition(scenario), cashEvent: made.trade.cashEvent,
            terms: made.trade.terms)
        #expect(throws: DomainValidationError.missingReference("history trade owner")) {
            try scenario.evaluate(
                CostBasisRecords(position: scenario.position, trades: [stray], events: [made.event]))
        }
    }

    @Test func cashSelectionForAnUnknownTradeIsRejected() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let selection = try TradeCashSelection(
            trade: .init(spaceID: scenario.metadata.spaceID, id: EntityID<Trade>()), components: [])
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position), actions: [], acquisitionTrades: [:],
            cashSelections: [selection])
        #expect(throws: DomainValidationError.missingReference("trade cash selection")) {
            try scenario.evaluate(records)
        }
    }
}
