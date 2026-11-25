import Testing
import VeyrandiCore

struct CostAverageDisposalTests {
    @Test func untouchedLotKeepsItsCostWhenTheAverageIsUndefined() throws {
        let fixture = try CostDisposalFixture()
        let first = try fixture.lot(day: 1, quantity: "10", cost: "100")
        let second = try fixture.lot(day: 2, quantity: "5", cost: nil)
        let third = try fixture.lot(day: 3, quantity: "4", cost: "40")
        let inventory = try fixture.inventory([first, second, third])
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "4", gross: "60"), inventory: inventory, policy: .average)
        #expect(result.disposedBasis == nil)
        #expect(result.realizedGain == nil)
        let costs = result.inventory.lots.map(\.cost)
        #expect(costs == [nil, nil, try CostDisposalFixture.money("40")])
        #expect(
            result.inventory.lots.map(\.quantity) == [
                try ExactDecimal("6"), try ExactDecimal("5"), try ExactDecimal("4"),
            ])
    }

    @Test func knownAverageStillSpreadsTheCostOverAllLots() throws {
        let fixture = try CostDisposalFixture()
        let inventory = try fixture.inventory([
            fixture.lot(day: 1, quantity: "10", cost: "100"), fixture.lot(day: 2, quantity: "10", cost: "300"),
        ])
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "5", gross: "120"), inventory: inventory, policy: .average)
        #expect(result.disposedBasis == (try CostDisposalFixture.money("100")))
        #expect(result.realizedGain == (try CostDisposalFixture.money("20")))
        #expect(
            result.inventory.lots.map(\.cost) == [
                try CostDisposalFixture.money("100"), try CostDisposalFixture.money("200"),
            ])
    }
}
