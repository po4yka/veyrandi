import Testing
import VeyrandiCore

struct CostDisposalFeeTests {
    private func expect(
        _ result: CostBasisDisposal, basis: String, net: String, gain: String
    ) throws {
        #expect(result.disposedBasis == (try CostDisposalFixture.money(basis)))
        #expect(result.netProceeds == (try CostDisposalFixture.money(net)))
        #expect(result.realizedGain == (try CostDisposalFixture.money(gain)))
    }

    @Test func fifoSubtractsTheSaleFeeFromTheProceeds() throws {
        let fixture = try CostDisposalFixture()
        let inventory = try fixture.inventory([fixture.lot(day: 1, quantity: "10", cost: "100")])
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "10", gross: "150", fees: "3"), inventory: inventory, policy: .fifo)
        try expect(result, basis: "100", net: "147", gain: "47")
    }

    @Test func averageSubtractsTheSaleFeeFromTheProceeds() throws {
        let fixture = try CostDisposalFixture()
        let inventory = try fixture.inventory([
            fixture.lot(day: 1, quantity: "5", cost: "40"), fixture.lot(day: 2, quantity: "5", cost: "60"),
        ])
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "4", gross: "100", fees: "2"), inventory: inventory, policy: .average)
        // The average cost is 100 / 10 = 10 per unit, so 4 units carry 40.
        try expect(result, basis: "40", net: "98", gain: "58")
    }

    @Test func selectedLotsSubtractTheSaleFeeFromTheProceeds() throws {
        let fixture = try CostDisposalFixture()
        let first = try fixture.lot(day: 1, quantity: "10", cost: "100")
        let second = try fixture.lot(day: 2, quantity: "5", cost: "60")
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "5", gross: "90", fees: "5"), inventory: fixture.inventory([first, second]),
            policy: .selectedLots, selected: [fixture.selection(second, "3"), fixture.selection(first, "2")])
        // 3 units at 12 and 2 units at 10 carry 36 + 20.
        try expect(result, basis: "56", net: "85", gain: "29")
    }

    @Test func acquisitionCostAddsTheFeesToTheGrossAmount() throws {
        let fixture = try CostDisposalFixture()
        let terms = { (fees: String) in
            try Trade(
                metadata: fixture.metadata, position: fixture.reference,
                cashEvent: ScopedReference(spaceID: fixture.metadata.spaceID, id: EntityID()),
                terms: TradeTerms(
                    side: .buy, quantity: ExactDecimal("10"), gross: Money("100", currency: .usd),
                    fees: Money(fees, currency: .usd), date: CapitalCalculationFixture.date(1)))
        }
        #expect(try CostBasisEngine.acquisitionCost(terms("2.5")) == CostDisposalFixture.money("102.5"))
        #expect(try CostBasisEngine.acquisitionCost(terms("0")) == CostDisposalFixture.money("100"))
        #expect(throws: DomainValidationError.invalidValue("acquisition side")) {
            try CostBasisEngine.acquisitionCost(fixture.sell(quantity: "1", gross: "10"))
        }
    }

    @Test func aBuyThenSellRoundTripUsesTheFeeInclusiveCost() throws {
        let fixture = try CostDisposalFixture()
        let buy = try Trade(
            metadata: fixture.metadata, position: fixture.reference,
            cashEvent: ScopedReference(spaceID: fixture.metadata.spaceID, id: EntityID()),
            terms: TradeTerms(
                side: .buy, quantity: ExactDecimal("10"), gross: Money("100", currency: .usd),
                fees: Money("5", currency: .usd), date: CapitalCalculationFixture.date(1)))
        let cost = try CostBasisEngine.acquisitionCost(buy)
        let lot = try fixture.lot(day: 1, quantity: "10", cost: "105")
        #expect(cost == (try CostDisposalFixture.money("105")))
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "10", gross: "130", fees: "4"), inventory: fixture.inventory([lot]),
            policy: .fifo)
        try expect(result, basis: "105", net: "126", gain: "21")
    }
}
