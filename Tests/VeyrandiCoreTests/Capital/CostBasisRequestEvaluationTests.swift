import Testing
import VeyrandiCore

struct CostBasisRequestEvaluationTests {
    private func evaluate(
        _ fixture: CostDisposalFixture, trade: Trade, cutoffDay: Int
    ) throws -> FinancialCalculationResult<CostBasisDisposal> {
        let lot = try fixture.lot(day: 1, quantity: "10", cost: "100")
        let context = try CapitalCalculationFixture.context(
            metadata: fixture.metadata, cutoff: CapitalCalculationFixture.date(cutoffDay))
        return try CostBasisEngine.evaluate(
            .init(trade: trade, inventory: fixture.inventory([lot]), policy: .fifo),
            context: context, currentBasis: context.basis)
    }

    @Test func requestedDisposalReturnsTheDisposedBasisWithoutGaps() throws {
        let fixture = try CostDisposalFixture()
        let result = try evaluate(fixture, trade: fixture.sell(quantity: "4", gross: "60"), cutoffDay: 28)
        #expect(result.formula == "lot-cost-basis")
        #expect(result.gaps.isEmpty)
        #expect(result.value?.disposedBasis == (try CostDisposalFixture.money("40")))
    }

    @Test func requestedDisposalAfterTheCutoffIsRejected() throws {
        let fixture = try CostDisposalFixture()
        let trade = try fixture.sell(quantity: "4", gross: "60", day: 10)
        #expect(throws: DomainValidationError.outOfRange("future disposal")) {
            try evaluate(fixture, trade: trade, cutoffDay: 5)
        }
    }

    @Test func inventoryRejectsADisposalOfALotThatIsNotListed() throws {
        let fixture = try CostDisposalFixture()
        let listed = try fixture.lot(day: 1, quantity: "10", cost: "100")
        let other = try fixture.lot(day: 2, quantity: "5", cost: "50")
        let trade = try fixture.sell(quantity: "1", gross: "12")
        let disposal = try LotDisposal(
            metadata: fixture.metadata, lot: .init(spaceID: fixture.metadata.spaceID, id: other.id),
            trade: .init(spaceID: fixture.metadata.spaceID, id: trade.id), quantity: ExactDecimal("1"))
        #expect(throws: DomainValidationError.missingReference("disposed inventory lot")) {
            try CostBasisEngine.inventory(
                position: fixture.reference, currency: .usd, lots: [listed], disposals: [disposal])
        }
    }
}
