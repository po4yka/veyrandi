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
    private struct PairSet {
        var lots: [CostLot] = []
        var trades: [Trade] = []
        var events: [LedgerEvent] = []
        var acquisitions: [EntityID<CostLot>: ScopedReference<Trade>] = [:]
    }

    private func pairs(_ scenario: HistoryScenario) throws -> PairSet {
        var set = PairSet()
        let anchor = try CapitalCalculationFixture.date()
        for index in 0..<400 {
            let buyDate = try anchor.adding(days: 2 * index + 1)
            let buy = try scenario.trade(.buy, quantity: "1", gross: "10", on: buyDate)
            let lot = try scenario.lot(on: buyDate, quantity: "1", cost: "10")
            let sell = try scenario.trade(.sell, quantity: "1", gross: "12", on: buyDate.adding(days: 1))
            set.lots.append(lot)
            set.trades += [buy.trade, sell.trade]
            set.events += [buy.event, sell.event]
            set.acquisitions[lot.id] = ScopedReference(spaceID: scenario.metadata.spaceID, id: buy.trade.id)
        }
        return set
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

struct HistorySameDayOrderTests {
    @Test(arguments: [1, 2, 3])
    func sellDrawsFromTheSameDayBuyWhateverTheIDs(sellRank: Int) throws {
        let scenario = try HistoryScenario()
        let ranks = [1, 2, 3].filter { $0 != sellRank }
        let buy = try scenario.trade(
            .buy, quantity: "1", gross: "10", day: 2, id: EntityID(HistoryScenario.uuid(ranks[0])))
        let sell = try scenario.trade(
            .sell, quantity: "1", gross: "12", day: 2, id: EntityID(HistoryScenario.uuid(sellRank)))
        let lot = try scenario.lot(day: 2, quantity: "1", cost: "10")
        let records = CostBasisRecords(
            base: CostBasisRecords(
                position: scenario.position, lots: [lot], trades: [buy.trade, sell.trade],
                events: [buy.event, sell.event]),
            actions: [],
            acquisitionTrades: [lot.id: ScopedReference(spaceID: scenario.metadata.spaceID, id: buy.trade.id)])
        let result = try scenario.evaluate(records)
        let sale = try #require(
            result.value?.realized[ScopedReference(spaceID: scenario.metadata.spaceID, id: sell.trade.id)])
        #expect(sale.realizedGain == MoneyCalculations.quantity(try Money("2", currency: .usd)))
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("0")])
    }

    @Test(arguments: [1, 2, 3])
    func averageCostDoesNotDependOnTheIDOrder(sellRank: Int) throws {
        let scenario = try HistoryScenario(policy: .average)
        let ranks = [1, 2, 3].filter { $0 != sellRank }
        let cheap = try scenario.trade(
            .buy, quantity: "1", gross: "10", day: 2, id: EntityID(HistoryScenario.uuid(ranks[0])))
        let dear = try scenario.trade(
            .buy, quantity: "1", gross: "30", day: 2, id: EntityID(HistoryScenario.uuid(ranks[1])))
        let sell = try scenario.trade(
            .sell, quantity: "1", gross: "25", day: 2, id: EntityID(HistoryScenario.uuid(sellRank)))
        let cheapLot = try scenario.lot(day: 2, quantity: "1", cost: "10")
        let dearLot = try scenario.lot(day: 2, quantity: "1", cost: "30")
        let reference = ScopedReference<Trade>.init
        let space = scenario.metadata.spaceID
        let records = CostBasisRecords(
            base: CostBasisRecords(
                position: scenario.position, lots: [cheapLot, dearLot],
                trades: [cheap.trade, dear.trade, sell.trade], events: [cheap.event, dear.event, sell.event]),
            actions: [],
            acquisitionTrades: [
                cheapLot.id: reference(space, cheap.trade.id), dearLot.id: reference(space, dear.trade.id),
            ])
        let result = try scenario.evaluate(records)
        let sale = try #require(result.value?.realized[reference(space, sell.trade.id)])
        #expect(sale.disposedBasis == MoneyCalculations.quantity(try Money("20", currency: .usd)))
        #expect(sale.realizedGain == MoneyCalculations.quantity(try Money("5", currency: .usd)))
    }

    @Test func twoQuantityChangingActionsOnOneDateFail() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let first = try scenario.action(.split(ratio: ExactDecimal("2")), day: 2)
        let second = try scenario.action(.split(ratio: ExactDecimal("3")), day: 2)
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]),
            actions: [first, second], acquisitionTrades: [:])
        #expect(throws: DomainValidationError.invalidValue("same-day corporate actions")) {
            try scenario.evaluate(records)
        }
    }

    @Test func aSplitAndADistributionOnOneDateAreAllowed() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let split = try scenario.action(.split(ratio: ExactDecimal("2")), day: 2)
        let distribution = try scenario.action(.distribution(perUnit: Money("0.40", currency: .usd)), day: 2)
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]),
            actions: [split, distribution], acquisitionTrades: [:])
        let result = try scenario.evaluate(records)
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("6")])
    }
}

struct HistoryOpeningCostTests {
    private func records(
        _ scenario: HistoryScenario, costs: [String?]
    ) throws -> CostBasisRecords {
        CostBasisRecords(
            position: scenario.position,
            lots: try costs.map { try scenario.lot(quantity: "1", cost: $0) })
    }

    @Test func lotCostAbovePositionCostFails() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lots = try scenario.lot(quantity: "3", cost: "250")
        #expect(throws: DomainValidationError.invalidValue("opening lot cost")) {
            try scenario.evaluate(CostBasisRecords(position: scenario.position, lots: [lots]))
        }
    }

    @Test func lotCostBelowPositionCostFailsWhenAllAreKnown() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        #expect(throws: DomainValidationError.invalidValue("opening lot cost")) {
            try scenario.evaluate(records(scenario, costs: ["30", "30", "30"]))
        }
    }

    @Test func equalKnownCostsPass() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let result = try scenario.evaluate(records(scenario, costs: ["50", "30", "20"]))
        #expect(result.gaps.isEmpty)
    }

    @Test func unknownLotCostsPassWithAGap() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let result = try scenario.evaluate(records(scenario, costs: [nil, nil, nil]))
        #expect(result.gaps == ["unknown retained cost basis"])
    }

    @Test func knownCostsBelowPositionCostPassWhenOneIsUnknown() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let result = try scenario.evaluate(records(scenario, costs: ["60", nil, "10"]))
        #expect(result.gaps == ["unknown retained cost basis"])
    }

    @Test func knownCostsAbovePositionCostFailWhenOneIsUnknown() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        #expect(throws: DomainValidationError.invalidValue("opening lot cost")) {
            try scenario.evaluate(records(scenario, costs: ["80", nil, "30"]))
        }
    }

    @Test func positionWithoutCostAcceptsAnyLotCosts() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let result = try scenario.evaluate(records(scenario, costs: ["80", nil, "30"]))
        #expect(result.value?.inventory.lots.count == 3)
    }
}

struct HistoryDisposalRowTests {
    private func records(
        _ scenario: HistoryScenario, rows: [String], saleQuantity: String = "5"
    ) throws -> (records: CostBasisRecords, sale: ScopedReference<Trade>, lot: CostLot) {
        let lot = try scenario.lot(quantity: "10", cost: "100")
        let sale = try scenario.trade(.sell, quantity: saleQuantity, gross: "60", day: 2)
        let disposals = try rows.map { try scenario.disposal(lot: lot, trade: sale.trade, quantity: $0) }
        return (
            CostBasisRecords(
                position: scenario.position, lots: [lot], trades: [sale.trade], disposals: disposals,
                events: [sale.event]),
            ScopedReference(spaceID: scenario.metadata.spaceID, id: sale.trade.id), lot
        )
    }

    @Test func severalRowsOfOneLotSumToTheFifoAllocation() throws {
        let scenario = try HistoryScenario(quantity: "10", cost: "100")
        let set = try records(scenario, rows: ["2", "3"])
        let result = try scenario.evaluate(set.records)
        let sale = try #require(result.value?.realized[set.sale])
        let expected = try SpecificLotQuantity(
            lot: ScopedReference(spaceID: scenario.metadata.spaceID, id: set.lot.id), quantity: ExactDecimal("5"))
        #expect(sale.allocations == [expected])
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("5")])
    }

    @Test func rowsThatDisagreeWithTheFifoAllocationStillFail() throws {
        let scenario = try HistoryScenario(quantity: "10", cost: "100")
        let set = try records(scenario, rows: ["2", "2"])
        #expect(throws: DomainValidationError.invalidValue("actual lot allocation disagrees with selected policy")) {
            try scenario.evaluate(set.records)
        }
    }

    @Test func severalRowsOfOneLotAreTheSelectedLotsOfASelectedLotPolicy() throws {
        let scenario = try HistoryScenario(quantity: "10", cost: "100", policy: .selectedLots)
        let set = try records(scenario, rows: ["2", "3"])
        let result = try scenario.evaluate(set.records)
        let sale = try #require(result.value?.realized[set.sale])
        #expect(sale.allocations.map(\.quantity) == [try ExactDecimal("5")])
    }
}

struct HistoryCorporateChainTests {
    private func asset() -> EntityID<Asset> { EntityID() }

    private func reference(_ scenario: HistoryScenario, _ id: EntityID<Asset>) -> ScopedReference<Asset> {
        ScopedReference(spaceID: scenario.metadata.spaceID, id: id)
    }

    /// The only lot of the scenario with the quantity and cost the conversion should leave.
    private func reviewed(
        _ scenario: HistoryScenario, lot: CostLot, action: CorporateAction, quantity: String
    ) throws -> CorporateLotAdjustment {
        let replacement = try CostInventoryLot(
            lot: ScopedReference(spaceID: scenario.metadata.spaceID, id: lot.id),
            acquired: lot.basis.acquired, quantity: ExactDecimal(quantity),
            cost: MoneyCalculations.quantity(Money("100", currency: .usd)))
        return CorporateLotAdjustment(
            action: ScopedReference(spaceID: scenario.metadata.spaceID, id: action.id), lots: [replacement],
            basis: .preserve)
    }

    @Test func splitOfAnUnrelatedAssetFails() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let stray = try scenario.action(
            .split(ratio: ExactDecimal("2")), day: 2, asset: reference(scenario, asset()))
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]), actions: [stray],
            acquisitionTrades: [:])
        #expect(throws: DomainValidationError.invalidValue("unrelated corporate action")) {
            try scenario.evaluate(records)
        }
    }

    @Test func unrelatedActionsThatAreTrashedOrAfterTheCutoffAreIgnored() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let unrelated = reference(scenario, asset())
        let trashed = try scenario.action(
            .split(ratio: ExactDecimal("2")), day: 2, asset: unrelated, metadata: scenario.trashed())
        let later = try scenario.action(.split(ratio: ExactDecimal("2")), day: 20, asset: unrelated)
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]), actions: [trashed, later],
            acquisitionTrades: [:])
        let result = try scenario.evaluate(records, cutoffDay: 10)
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("3")])
    }

    @Test func splitOfTheTargetBeforeTheConversionFails() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let target = reference(scenario, asset())
        let conversion = try scenario.action(.conversion(target: target, ratio: ExactDecimal("2")), day: 3)
        let early = try scenario.action(.split(ratio: ExactDecimal("2")), day: 2, asset: target)
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]), actions: [conversion, early],
            acquisitionTrades: [:],
            corporateLots: [try reviewed(scenario, lot: lot, action: conversion, quantity: "6")])
        #expect(throws: DomainValidationError.invalidValue("unrelated corporate action")) {
            try scenario.evaluate(records)
        }
    }

    @Test func conversionChainFromAToBToCAppliesEachStep() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let secondAsset = reference(scenario, asset())
        let thirdAsset = reference(scenario, asset())
        let first = try scenario.action(.conversion(target: secondAsset, ratio: ExactDecimal("2")), day: 2)
        let second = try scenario.action(
            .conversion(target: thirdAsset, ratio: ExactDecimal("1")), day: 3, asset: secondAsset)
        let third = try scenario.action(.split(ratio: ExactDecimal("2")), day: 4, asset: thirdAsset)
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]),
            actions: [third, first, second], acquisitionTrades: [:],
            corporateLots: [
                try reviewed(scenario, lot: lot, action: first, quantity: "6"),
                try reviewed(scenario, lot: lot, action: second, quantity: "6"),
            ])
        let result = try scenario.evaluate(records)
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("12")])
        #expect(
            result.value?.inventory.lots.map(\.cost) == [try MoneyCalculations.quantity(Money("100", currency: .usd))])
    }

    /// A distribution does not change the quantity, so it belongs to the asset held at the start of its date.
    @Test(arguments: [true, false])
    func distributionOfTheOldAssetOnTheConversionDateIsAcceptedInEitherIDOrder(distributionFirst: Bool) throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let target = reference(scenario, asset())
        let conversion = try scenario.action(
            .conversion(target: target, ratio: ExactDecimal("2")), day: 2,
            id: EntityID(HistoryScenario.uuid(distributionFirst ? 2 : 1)))
        let distribution = try scenario.action(
            .distribution(perUnit: Money("1", currency: .usd)), day: 2,
            id: EntityID(HistoryScenario.uuid(distributionFirst ? 1 : 2)))
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]),
            actions: [conversion, distribution], acquisitionTrades: [:],
            corporateLots: [try reviewed(scenario, lot: lot, action: conversion, quantity: "6")])
        let result = try scenario.evaluate(records)
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("6")])
    }

    @Test func distributionOfTheNewAssetOnTheConversionDateFails() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let target = reference(scenario, asset())
        let conversion = try scenario.action(.conversion(target: target, ratio: ExactDecimal("2")), day: 2)
        let distribution = try scenario.action(
            .distribution(perUnit: Money("1", currency: .usd)), day: 2, asset: target)
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [lot]),
            actions: [conversion, distribution], acquisitionTrades: [:],
            corporateLots: [try reviewed(scenario, lot: lot, action: conversion, quantity: "6")])
        #expect(throws: DomainValidationError.invalidValue("unrelated corporate action")) {
            try scenario.evaluate(records)
        }
    }
}
