import Foundation
import Testing
import VeyrandiCore

/// Two sells on one date. Acceptance allocates the later sell against what the earlier sell left, so the
/// replay must apply them in the order they were recorded, whatever their IDs.
struct HistorySameDaySellOrderTests {
    @Test(arguments: [(1, 2), (2, 1)])
    func sameDaySellsReplayInRecordedOrderWhateverTheIDs(earlierRank: Int, laterRank: Int) throws {
        let scenario = try HistoryScenario(quantity: "5", cost: "50")
        let space = scenario.metadata.spaceID
        func recorded(_ seconds: TimeInterval) throws -> RecordMetadata {
            try RecordMetadata.fixture(spaceID: space, createdAt: Date(timeIntervalSince1970: seconds))
        }
        let opening = try scenario.lot(day: 1, quantity: "5", cost: "50")
        let buy = try scenario.trade(.buy, quantity: "5", gross: "60", day: 2)
        let bought = try scenario.lot(day: 2, quantity: "5", cost: "60")
        let earlier = try scenario.trade(
            .sell, quantity: "5", gross: "70", day: 3, id: EntityID(HistoryScenario.uuid(earlierRank)),
            metadata: recorded(10))
        let later = try scenario.trade(
            .sell, quantity: "3", gross: "45", day: 3, id: EntityID(HistoryScenario.uuid(laterRank)),
            metadata: recorded(20))
        let records = CostBasisRecords(
            base: CostBasisRecords(
                position: scenario.position, lots: [opening, bought],
                trades: [buy.trade, earlier.trade, later.trade],
                disposals: [
                    try scenario.disposal(lot: opening, trade: earlier.trade, quantity: "5"),
                    try scenario.disposal(lot: bought, trade: later.trade, quantity: "3"),
                ], events: [buy.event, earlier.event, later.event]),
            actions: [],
            acquisitionTrades: [bought.id: ScopedReference(spaceID: space, id: buy.trade.id)])
        let history = try #require(try scenario.evaluate(records).value)
        #expect(history.inventory.lots.map(\.quantity) == [try ExactDecimal("2")])
        let first = try #require(history.realized[ScopedReference(spaceID: space, id: earlier.trade.id)])
        #expect(first.disposedBasis == MoneyCalculations.quantity(try Money("50", currency: .usd)))
        let second = try #require(history.realized[ScopedReference(spaceID: space, id: later.trade.id)])
        #expect(second.disposedBasis == MoneyCalculations.quantity(try Money("36", currency: .usd)))
    }
}
