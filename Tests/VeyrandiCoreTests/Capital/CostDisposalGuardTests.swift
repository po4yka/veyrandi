import Testing
import VeyrandiCore

struct CostDisposalGuardTests {
    private func setup() throws -> (CostDisposalFixture, CostLot, CostLot) {
        let fixture = try CostDisposalFixture()
        return (
            fixture, try fixture.lot(day: 1, quantity: "3", cost: "30"),
            try fixture.lot(day: 2, quantity: "2", cost: "40")
        )
    }

    @Test func sellingMoreThanTheInventoryHoldsIsOutOfRange() throws {
        let (fixture, first, second) = try setup()
        let inventory = try fixture.inventory([first, second])
        #expect(throws: DomainValidationError.outOfRange("inventory oversale")) {
            try CostBasisEngine.dispose(
                fixture.sell(quantity: "6", gross: "60"), inventory: inventory, policy: .fifo)
        }
    }

    @Test func selectedQuantityMustEqualTheSoldQuantity() throws {
        let (fixture, first, second) = try setup()
        let inventory = try fixture.inventory([first, second])
        #expect(throws: DomainValidationError.invalidValue("selected disposal quantity")) {
            try CostBasisEngine.dispose(
                fixture.sell(quantity: "2", gross: "20"), inventory: inventory, policy: .selectedLots,
                selected: [fixture.selection(first, "1")])
        }
    }

    @Test func aSelectedLotAppearsOnce() throws {
        let (fixture, first, second) = try setup()
        let inventory = try fixture.inventory([first, second])
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try CostBasisEngine.dispose(
                fixture.sell(quantity: "2", gross: "20"), inventory: inventory, policy: .selectedLots,
                selected: [fixture.selection(first, "1"), fixture.selection(first, "1")])
        }
    }

    @Test func aSelectedLotCannotGiveMoreThanItHolds() throws {
        let (fixture, first, second) = try setup()
        let inventory = try fixture.inventory([first, second])
        #expect(throws: DomainValidationError.outOfRange("selected lot cap")) {
            try CostBasisEngine.dispose(
                fixture.sell(quantity: "4", gross: "40"), inventory: inventory, policy: .selectedLots,
                selected: [fixture.selection(second, "4")])
        }
    }

    @Test func aSelectedLotMustBelongToTheInventory() throws {
        let (fixture, first, second) = try setup()
        let inventory = try fixture.inventory([first])
        #expect(throws: DomainValidationError.missingReference("selected disposal lot")) {
            try CostBasisEngine.dispose(
                fixture.sell(quantity: "1", gross: "10"), inventory: inventory, policy: .selectedLots,
                selected: [fixture.selection(second, "1")])
        }
    }

    @Test(arguments: [CostBasisPolicy.fifo, .average])
    func selectedLotsAreUnexpectedUnderAnAutomaticPolicy(policy: CostBasisPolicy) throws {
        let (fixture, first, second) = try setup()
        let inventory = try fixture.inventory([first, second])
        #expect(throws: DomainValidationError.invalidValue("unexpected selected lots")) {
            try CostBasisEngine.dispose(
                fixture.sell(quantity: "1", gross: "10"), inventory: inventory, policy: policy,
                selected: [fixture.selection(first, "1")])
        }
    }

    @Test(arguments: [0, 1])
    func aSplitRatioOfZeroOrLessIsOutOfRange(index: Int) throws {
        let (fixture, first, second) = try setup()
        let inventory = try fixture.inventory([first, second])
        let ratio = ["0", "-1"][index]
        #expect(throws: DomainValidationError.outOfRange("lot split ratio")) {
            try CostBasisEngine.split(inventory, ratio: ExactDecimal(ratio))
        }
    }

    @Test func lotsAcquiredOnTheSameDayAreSoldInLotIDOrder() throws {
        let fixture = try CostDisposalFixture()
        let low = try fixture.lot(
            day: 1, quantity: "2", cost: "20", id: EntityID(HistoryScenario.uuid(1)))
        let high = try fixture.lot(
            day: 1, quantity: "2", cost: "60", id: EntityID(HistoryScenario.uuid(2)))
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "3", gross: "90"), inventory: fixture.inventory([high, low]), policy: .fifo)
        #expect(result.allocations.map(\.lot.id) == [low.id, high.id])
        #expect(result.allocations.map(\.quantity) == [try ExactDecimal("2"), try ExactDecimal("1")])
        // The low lot gives 20 and half of the high lot gives 30.
        #expect(result.disposedBasis == (try CostDisposalFixture.money("50")))
        #expect(
            result.inventory.lots.map(\.cost) == [
                try CostDisposalFixture.money("30"), try CostDisposalFixture.money("0"),
            ])
    }

    @Test func averageDisposalLeavesTheRemainingCostOfEveryLot() throws {
        let (fixture, first, second) = try setup()
        let result = try CostBasisEngine.dispose(
            fixture.sell(quantity: "2", gross: "50"), inventory: fixture.inventory([first, second]),
            policy: .average)
        // The average cost is 70 / 5 = 14. First lot is valued at 42 and gives up two thirds of 14 * 3.
        #expect(result.disposedBasis == (try CostDisposalFixture.money("28")))
        #expect(result.realizedGain == (try CostDisposalFixture.money("22")))
        #expect(
            result.inventory.lots.map(\.cost) == [
                try CostDisposalFixture.money("14"), try CostDisposalFixture.money("28"),
            ])
    }
}
