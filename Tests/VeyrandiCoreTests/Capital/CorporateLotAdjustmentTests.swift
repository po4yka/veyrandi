import Foundation
import Testing
import VeyrandiCore

/// One position with a single lot of 3 units that cost 100 USD on 2026-01-01.
struct LotAdjustmentScenario {
    let metadata: RecordMetadata
    let position: AssetPosition
    let reference: ScopedReference<AssetPosition>
    let lot: CostLot
    let inventory: CostBasisInventory

    init() throws {
        metadata = try RecordMetadata(spaceID: SpaceID())
        position = try CapitalCalculationFixture.position(metadata)
        reference = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        lot = try CostLot(
            metadata: metadata, position: reference,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        inventory = try CostBasisEngine.inventory(position: reference, currency: .usd, lots: [lot])
    }

    func action(
        _ kind: CorporateActionKind, day: Int = 2, metadata override: RecordMetadata? = nil
    ) throws -> CorporateAction {
        try CorporateAction(
            metadata: override ?? metadata, asset: position.asset, date: CapitalCalculationFixture.date(day),
            kind: kind)
    }

    func split(ratio: String = "2") throws -> CorporateAction {
        try action(.split(ratio: ExactDecimal(ratio)))
    }

    func money(_ amount: String) throws -> ExactQuantity {
        MoneyCalculations.quantity(try Money(amount, currency: .usd))
    }

    /// The original lot with a new quantity and cost.
    func replacementLot(quantity: String, cost: String?) throws -> CostInventoryLot {
        try CostInventoryLot(
            lot: inventory.lots[0].lot, acquired: inventory.lots[0].acquired,
            quantity: ExactDecimal(quantity), cost: cost.map { try money($0) })
    }

    func adjustment(
        for action: CorporateAction, lots: [CostInventoryLot], basis: CorporateBasisTreatment
    ) -> CorporateLotAdjustment {
        CorporateLotAdjustment(
            action: ScopedReference(spaceID: metadata.spaceID, id: action.id), lots: lots, basis: basis)
    }

    func apply(
        _ action: CorporateAction, lots: [CostInventoryLot], basis: CorporateBasisTreatment
    ) throws -> CostBasisInventory {
        try CostBasisEngine.corporateAction(
            inventory, action: action, adjustment: adjustment(for: action, lots: lots, basis: basis))
    }
}

struct CorporateLotAdjustmentTests {
    @Test func replacementQuantityMustEqualTheSplitQuantity() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        #expect(throws: DomainValidationError.invalidValue("corporate lot quantity conservation")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "5", cost: "100")], basis: .preserve)
        }
        let result = try scenario.apply(
            split, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: .preserve)
        #expect(result.lots.map(\.quantity) == [try ExactDecimal("6")])
    }

    @Test func preserveRequiresTheSameTotalCost() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        #expect(throws: DomainValidationError.invalidValue("corporate lot basis conservation")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "90")], basis: .preserve)
        }
        let result = try scenario.apply(
            split, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: .preserve)
        #expect(result.lots[0].cost == (try scenario.money("100")))
    }

    @Test func fractionKeepsThatPartOfTheTotalCost() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let half = try CorporateBasisTreatment.fraction(ExactDecimal("0.5"))
        #expect(throws: DomainValidationError.invalidValue("corporate lot basis conservation")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: half)
        }
        let result = try scenario.apply(
            split, lots: [scenario.replacementLot(quantity: "6", cost: "50")], basis: half)
        #expect(result.lots[0].cost == (try scenario.money("50")))
    }

    @Test func fractionAboveOneIsRejected() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        #expect(throws: DomainValidationError.outOfRange("fraction")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "150")],
                basis: .fraction(ExactDecimal("1.5")))
        }
    }

    @Test func replacementCostSetsTheNewTotal() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let eighty = try CorporateBasisTreatment.replacement(scenario.money("80"))
        #expect(throws: DomainValidationError.invalidValue("corporate lot basis conservation")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: eighty)
        }
        let result = try scenario.apply(
            split, lots: [scenario.replacementLot(quantity: "6", cost: "80")], basis: eighty)
        #expect(result.lots[0].cost == (try scenario.money("80")))
    }

    @Test func replacementCostMustBeUsdAndNotNegative() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let euro = ExactQuantity(
            value: ExactRational(try ExactDecimal("80")), unit: .money(.eur))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "80")],
                basis: .replacement(euro))
        }
        let negative = ExactQuantity(
            value: ExactRational(try ExactDecimal("-1")), unit: .money(.usd))
        #expect(throws: DomainValidationError.outOfRange("replacement basis")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "80")],
                basis: .replacement(negative))
        }
    }

    @Test func replacementWithoutCostLeavesTheBasisUnknown() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        #expect(throws: DomainValidationError.invalidValue("corporate lot basis conservation")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: .replacement(nil))
        }
        let result = try scenario.apply(
            split, lots: [scenario.replacementLot(quantity: "6", cost: nil)], basis: .replacement(nil))
        #expect(result.lots[0].cost == nil)
    }

    @Test func unknownTreatmentRequiresUnknownLotCosts() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        #expect(throws: DomainValidationError.invalidValue("corporate lot basis conservation")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: .unknown)
        }
        let result = try scenario.apply(
            split, lots: [scenario.replacementLot(quantity: "6", cost: nil)], basis: .unknown)
        #expect(result.lots[0].cost == nil)
    }

    @Test func quantityAdjustmentDecreaseAppliesTheExpectedQuantity() throws {
        let scenario = try LotAdjustmentScenario()
        let decrease = try scenario.action(
            .quantityAdjustment(position: scenario.reference, increase: false, quantity: ExactDecimal("1")))
        let result = try scenario.apply(
            decrease, lots: [scenario.replacementLot(quantity: "2", cost: "60")],
            basis: .replacement(scenario.money("60")))
        #expect(result.lots.map(\.quantity) == [try ExactDecimal("2")])
        #expect(result.lots[0].cost == (try scenario.money("60")))
    }

    @Test func quantityAdjustmentDecreasePastZeroIsRejected() throws {
        let scenario = try LotAdjustmentScenario()
        let decrease = try scenario.action(
            .quantityAdjustment(position: scenario.reference, increase: false, quantity: ExactDecimal("4")))
        #expect(throws: DomainValidationError.outOfRange("corporate quantity cap")) {
            try scenario.apply(decrease, lots: [], basis: .unknown)
        }
    }

    @Test func distributionDoesNotReplaceLots() throws {
        let scenario = try LotAdjustmentScenario()
        let distribution = try scenario.action(.distribution(perUnit: Money("0.40", currency: .usd)))
        #expect(throws: DomainValidationError.invalidValue("distribution does not replace lots")) {
            try scenario.apply(
                distribution, lots: [scenario.replacementLot(quantity: "3", cost: "100")], basis: .preserve)
        }
    }

    @Test func adjustmentForAnotherActionIsRejected() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let other = try scenario.split(ratio: "3")
        #expect(throws: DomainValidationError.missingReference("corporate lot action")) {
            try CostBasisEngine.corporateAction(
                scenario.inventory, action: split,
                adjustment: scenario.adjustment(
                    for: other, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: .preserve))
        }
    }

    @Test func historyNeedsTheReviewedAdjustmentOfAConversion() throws {
        let scenario = try LotAdjustmentScenario()
        let conversion = try scenario.action(
            .conversion(
                target: ScopedReference(spaceID: scenario.metadata.spaceID, id: EntityID()),
                ratio: ExactDecimal("2")))
        let base = CostBasisRecords(position: scenario.position, lots: [scenario.lot])
        let records = CostBasisRecords(base: base, actions: [conversion], acquisitionTrades: [:])
        let context = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(3))
        #expect(throws: DomainValidationError.missingReference("reviewed corporate lot basis")) {
            try CostBasisEngine.evaluate(records, context: context, currentBasis: context.basis)
        }
        let reviewed = CostBasisRecords(
            base: base, actions: [conversion], acquisitionTrades: [:],
            corporateLots: [
                scenario.adjustment(
                    for: conversion, lots: [try scenario.replacementLot(quantity: "6", cost: "100")],
                    basis: .preserve)
            ])
        let result = try CostBasisEngine.evaluate(reviewed, context: context, currentBasis: context.basis)
        #expect(result.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("6")])
    }
}

struct ReviewedReplacementLotTests {
    @Test func replacementLotAcquiredAfterTheActionDateIsRejected() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let later = try CostInventoryLot(
            lot: ScopedReference(spaceID: scenario.metadata.spaceID, id: EntityID()),
            acquired: CapitalCalculationFixture.date(3), quantity: ExactDecimal("6"),
            cost: scenario.money("100"))
        #expect(throws: DomainValidationError.outOfRange("replacement lot acquisition")) {
            try scenario.apply(split, lots: [later], basis: .preserve)
        }
    }

    @Test func reusedLotIdentifierKeepsItsAcquisitionDate() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let moved = try CostInventoryLot(
            lot: scenario.inventory.lots[0].lot, acquired: CapitalCalculationFixture.date(2),
            quantity: ExactDecimal("6"), cost: scenario.money("100"))
        #expect(throws: DomainValidationError.invalidValue("replacement lot acquisition")) {
            try scenario.apply(split, lots: [moved], basis: .preserve)
        }
    }

    @Test func newLotOnOrBeforeTheActionDateIsAllowed() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let relotted = try CostInventoryLot(
            lot: ScopedReference(spaceID: scenario.metadata.spaceID, id: EntityID()),
            acquired: CapitalCalculationFixture.date(2), quantity: ExactDecimal("6"),
            cost: scenario.money("100"))
        let result = try scenario.apply(split, lots: [relotted], basis: .preserve)
        #expect(result.lots == [relotted])
    }

    @Test func trashedActionIsRejected() throws {
        let scenario = try LotAdjustmentScenario()
        let trashed = try RecordMetadata(
            spaceID: scenario.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        let split = try scenario.action(.split(ratio: ExactDecimal("2")), metadata: trashed)
        #expect(throws: DomainValidationError.invalidValue("corporate action lifecycle")) {
            try scenario.apply(
                split, lots: [scenario.replacementLot(quantity: "6", cost: "100")], basis: .preserve)
        }
    }

    @Test func historyRejectsReviewedLotsForASplit() throws {
        let scenario = try LotAdjustmentScenario()
        let split = try scenario.split()
        let records = CostBasisRecords(
            base: CostBasisRecords(position: scenario.position, lots: [scenario.lot]),
            actions: [split], acquisitionTrades: [:],
            corporateLots: [
                scenario.adjustment(
                    for: split, lots: [try scenario.replacementLot(quantity: "6", cost: "999")],
                    basis: .replacement(try scenario.money("999")))
            ])
        let context = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(3))
        #expect(throws: DomainValidationError.invalidValue("reviewed lots need a conversion or adjustment")) {
            try CostBasisEngine.evaluate(records, context: context, currentBasis: context.basis)
        }
    }
}
