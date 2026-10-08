import Testing
import VeyrandiCore

struct HoldingQuantityPrecisionTests {
    @Test func wholeUnitAssetRejectsAFractionalAcquisition() throws {
        let scenario = try HoldingScenario(quantity: "2", cost: "20", precision: 0)
        let acquisition = try scenario.movement(.acquisition, "0.5", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition])
        #expect(throws: DomainValidationError.outOfRange("asset quantity precision")) { try scenario.evaluate(input) }
    }

    @Test func twoPlaceAssetAcceptsAQuarterUnit() throws {
        let scenario = try HoldingScenario(quantity: "2", cost: "20", precision: 2)
        let acquisition = try scenario.movement(.acquisition, "0.25", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition])
        #expect(try scenario.evaluate(input).value?.quantity == (try HoldingExpect.decimal("2.25")))
    }

    @Test func twoPlaceAssetRejectsAThirdDecimalPlace() throws {
        let scenario = try HoldingScenario(quantity: "2", cost: "20", precision: 2)
        let acquisition = try scenario.movement(.acquisition, "0.125", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition])
        #expect(throws: DomainValidationError.outOfRange("asset quantity precision")) { try scenario.evaluate(input) }
    }

    @Test func splitResultBelowThePrecisionIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30", precision: 0)
        let split = try scenario.action(.split(ratio: HoldingExpect.decimal("1.5")), day: 2)
        let input = AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, actions: [split])
        #expect(throws: DomainValidationError.outOfRange("asset quantity precision")) { try scenario.evaluate(input) }
    }

    @Test func fractionalOpeningQuantityIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "1.5", cost: "15", precision: 0)
        let input = AssetPositionInput(position: scenario.position, asset: scenario.assetRecord)
        #expect(throws: DomainValidationError.outOfRange("asset quantity precision")) { try scenario.evaluate(input) }
    }

    @Test func fractionalAdjustmentAmountIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30", precision: 0)
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: false, quantity: HoldingExpect.decimal("0.5")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
            basisTreatments: [adjustment.id: .preserve])
        #expect(throws: DomainValidationError.outOfRange("asset quantity precision")) { try scenario.evaluate(input) }
    }

    @Test func conversionResultIsNotCheckedAgainstTheSourceAsset() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30", precision: 0)
        let target = ScopedReference<Asset>(spaceID: scenario.metadata.spaceID, id: EntityID())
        let conversion = try scenario.action(.conversion(target: target, ratio: HoldingExpect.decimal("1.5")), day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [conversion],
            basisTreatments: [conversion.id: .preserve])
        #expect(try scenario.evaluate(input).value?.quantity == (try HoldingExpect.decimal("4.5")))
    }

    @Test func assetOfAnotherIDIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30")
        let other = try CapitalCalculationFixture.assetRecord(scenario.metadata)
        let input = AssetPositionInput(position: scenario.position, asset: other)
        #expect(throws: DomainValidationError.invalidValue("holding asset")) { try scenario.evaluate(input) }
    }

    @Test func precisionAboveThirtyEightIsRejectedAtCreation() throws {
        #expect(throws: DomainValidationError.outOfRange("asset precision")) {
            try AssetDefinition(name: "Share", kind: .share, unitName: "share", quantityPrecision: 39)
        }
        #expect(
            try AssetDefinition(name: "Share", kind: .share, unitName: "share", quantityPrecision: 38).quantityPrecision
                == 38)
    }
}
