import Foundation
import Testing
import VeyrandiCore

struct CostBasisHistoryTests {
    @Test func datedActualDisposalsDoNotApplyFutureRecords() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        let event = try CapitalCalculationFixture.assetEvent(
            metadata, gross: "50", fees: "1", on: CapitalCalculationFixture.date(2))
        let futureEvent = try CapitalCalculationFixture.assetEvent(
            metadata, gross: "100", on: CapitalCalculationFixture.date(4))
        let first = try trade(metadata, position: ref, event: event, quantity: "1", gross: "50", fees: "1")
        let future = try trade(metadata, position: ref, event: futureEvent, quantity: "2", gross: "100")
        let firstDisposal = try LotDisposal(
            metadata: metadata,
            lot: ScopedReference(spaceID: metadata.spaceID, id: lot.id),
            trade: ScopedReference(spaceID: metadata.spaceID, id: first.id), quantity: ExactDecimal("1"))
        let futureDisposal = try LotDisposal(
            metadata: metadata,
            lot: ScopedReference(spaceID: metadata.spaceID, id: lot.id),
            trade: ScopedReference(spaceID: metadata.spaceID, id: future.id), quantity: ExactDecimal("2"))
        let records = CostBasisRecords(
            position: position, lots: [lot], trades: [first, future],
            disposals: [firstDisposal, futureDisposal], events: [event, futureEvent])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let result = try CostBasisEngine.evaluate(records, context: context, currentBasis: context.basis)
        #expect(result.value?.inventory.lots[0].quantity == (try ExactDecimal("2")))
        #expect(
            result.value?.inventory.lots[0].cost?.value
                == (try ExactRational(numerator: ExactDecimal("200"), denominator: ExactDecimal("3"))))
        #expect(result.value?.realized.count == 1)
        #expect(result.gaps.isEmpty)
    }
    @Test func reviewedConversionConservesExactLotBasis() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        let inventory = try CostBasisEngine.inventory(position: ref, currency: .usd, lots: [lot])
        let action = try CorporateAction(
            metadata: metadata, asset: position.asset, date: CapitalCalculationFixture.date(2),
            kind: .conversion(
                target: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), ratio: ExactDecimal("2")))
        let newLot = try CostInventoryLot(
            lot: inventory.lots[0].lot, acquired: inventory.lots[0].acquired,
            quantity: ExactDecimal("6"), cost: inventory.lots[0].cost)
        let adjustment = CorporateLotAdjustment(
            action: ScopedReference(spaceID: metadata.spaceID, id: action.id),
            lots: [newLot], basis: .preserve)
        let result = try CostBasisEngine.corporateAction(inventory, action: action, adjustment: adjustment)
        #expect(result.lots[0].quantity == (try ExactDecimal("6")))
        #expect(result.lots[0].cost == inventory.lots[0].cost)
    }
    private func trade(
        _ metadata: RecordMetadata, position: ScopedReference<AssetPosition>, event: LedgerEvent,
        quantity: String, gross: String, fees: String = "0"
    ) throws -> Trade {
        try Trade(
            metadata: metadata, position: position,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: event.id),
            terms: TradeTerms(
                side: .sell, quantity: ExactDecimal(quantity), gross: Money(gross, currency: .usd),
                fees: Money(fees, currency: .usd), date: event.dates.financialDate))
    }
}

extension CostBasisHistoryTests {
    @Test func historicalDisposalBeforePositionAnchorRetainsExactOpeningRemainder() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try AssetPosition(
            metadata: metadata,
            asset: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            basis: PositionBasis(quantity: ExactDecimal("1"), asOf: CapitalCalculationFixture.date(3)))
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        let event = try CapitalCalculationFixture.assetEvent(
            metadata, gross: "100", on: CapitalCalculationFixture.date(2))
        let sold = try trade(metadata, position: ref, event: event, quantity: "2", gross: "100")
        let disposal = try LotDisposal(
            metadata: metadata,
            lot: ScopedReference(spaceID: metadata.spaceID, id: lot.id),
            trade: ScopedReference(spaceID: metadata.spaceID, id: sold.id), quantity: ExactDecimal("2"))
        let records = CostBasisRecords(
            position: position, lots: [lot], trades: [sold], disposals: [disposal], events: [event])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(4))
        let result = try CostBasisEngine.evaluate(records, context: context, currentBasis: context.basis)
        #expect(result.value?.inventory.lots[0].quantity == (try ExactDecimal("1")))
        #expect(
            result.value?.inventory.lots[0].cost?.value
                == (try ExactRational(numerator: ExactDecimal("100"), denominator: ExactDecimal("3"))))
    }
    @Test func emptyPositionHasKnownEmptyCostInventory() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata, quantity: "0", cost: nil)
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let result = try CostBasisEngine.evaluate(
            CostBasisRecords(position: position), context: context,
            currentBasis: context.basis)
        #expect(result.value?.inventory.lots.isEmpty == true)
        #expect(result.gaps.isEmpty)
    }
}

extension CostBasisHistoryTests {
    @Test func quantityAdjustmentForAnotherPositionDoesNotChangeTheHistory() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        let otherPosition = ScopedReference<AssetPosition>(spaceID: metadata.spaceID, id: EntityID())
        let action = try CorporateAction(
            metadata: metadata, asset: position.asset, date: CapitalCalculationFixture.date(2),
            kind: .quantityAdjustment(position: otherPosition, increase: false, quantity: ExactDecimal("1")))
        let records = CostBasisRecords(
            base: CostBasisRecords(position: position, lots: [lot]), actions: [action], acquisitionTrades: [:])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(3))
        let result = try CostBasisEngine.evaluate(records, context: context, currentBasis: context.basis)
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("3")])
    }
}
