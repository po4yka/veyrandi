import Testing
import VeyrandiCore

struct HistoryEarlyActionTests {
    /// An empty position anchored on 2026-01-01 with a buy of 4 units for 40 on January 5.
    private struct EmptyStart {
        let scenario: HistoryScenario
        let lot: CostLot
        let buy: (trade: Trade, event: LedgerEvent)

        init() throws {
            scenario = try HistoryScenario(quantity: "0", cost: nil)
            buy = try scenario.trade(.buy, quantity: "4", gross: "40", day: 5)
            lot = try scenario.lot(day: 5, quantity: "4", cost: "40")
        }

        func records(actions: [CorporateAction], corporateLots: [CorporateLotAdjustment] = []) -> CostBasisRecords {
            CostBasisRecords(
                base: CostBasisRecords(
                    position: scenario.position, lots: [lot], trades: [buy.trade], events: [buy.event]),
                actions: actions,
                acquisitionTrades: [lot.id: ScopedReference(spaceID: scenario.metadata.spaceID, id: buy.trade.id)],
                corporateLots: corporateLots)
        }
    }

    @Test func conversionBeforeAnyLotMovesTheAssetAndALaterSplitOfTheNewAssetApplies() throws {
        let start = try EmptyStart()
        let target = ScopedReference(spaceID: start.scenario.metadata.spaceID, id: EntityID<Asset>())
        let conversion = try start.scenario.action(.conversion(target: target, ratio: ExactDecimal("2")), day: 2)
        let split = try start.scenario.action(.split(ratio: ExactDecimal("2")), day: 6, asset: target)
        let result = try start.scenario.evaluate(start.records(actions: [conversion, split]))
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("8")])
        #expect(
            result.value?.inventory.lots.map(\.cost)
                == [try MoneyCalculations.quantity(Money("40", currency: .usd))])
        #expect(result.gaps.isEmpty)
    }

    @Test func unreviewedQuantityAdjustmentBeforeAnyLotIsSkipped() throws {
        let start = try EmptyStart()
        let adjustment = try start.scenario.action(
            .quantityAdjustment(position: start.scenario.reference, increase: false, quantity: ExactDecimal("1")),
            day: 2)
        let result = try start.scenario.evaluate(start.records(actions: [adjustment]))
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("4")])
    }

    @Test func reviewedIncreaseFromAnEmptyPositionIsApplied() throws {
        let start = try EmptyStart()
        let increase = try start.scenario.action(
            .quantityAdjustment(position: start.scenario.reference, increase: true, quantity: ExactDecimal("3")),
            day: 2)
        let granted = try CostInventoryLot(
            lot: ScopedReference(spaceID: start.scenario.metadata.spaceID, id: EntityID()),
            acquired: CapitalCalculationFixture.date(2), quantity: ExactDecimal("3"),
            cost: MoneyCalculations.quantity(Money("9", currency: .usd)))
        let adjustment = CorporateLotAdjustment(
            action: ScopedReference(spaceID: start.scenario.metadata.spaceID, id: increase.id), lots: [granted],
            basis: .replacement(try MoneyCalculations.quantity(Money("9", currency: .usd))))
        let result = try start.scenario.evaluate(start.records(actions: [increase], corporateLots: [adjustment]))
        #expect(
            Set(result.value?.inventory.lots.map(\.quantity) ?? [])
                == Set([try ExactDecimal("3"), try ExactDecimal("4")]))
    }

    @Test func reviewedDecreaseFromAnEmptyPositionIsRejected() throws {
        let start = try EmptyStart()
        let decrease = try start.scenario.action(
            .quantityAdjustment(position: start.scenario.reference, increase: false, quantity: ExactDecimal("1")),
            day: 2)
        let adjustment = CorporateLotAdjustment(
            action: ScopedReference(spaceID: start.scenario.metadata.spaceID, id: decrease.id), lots: [],
            basis: .preserve)
        #expect(throws: DomainValidationError.outOfRange("corporate quantity cap")) {
            try start.scenario.evaluate(start.records(actions: [decrease], corporateLots: [adjustment]))
        }
    }
}
