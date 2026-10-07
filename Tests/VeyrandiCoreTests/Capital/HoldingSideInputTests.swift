import Testing
import VeyrandiCore

struct HoldingSideInputTests {
    private func increase(_ scenario: HoldingScenario, _ increase: Bool) throws -> CorporateAction {
        try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: increase, quantity: HoldingExpect.decimal("1")),
            day: 2)
    }

    @Test func movementCostKeyedByAnUnknownIDIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let sale = try scenario.movement(.disposal, "1", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [sale],
            movementCosts: [EntityID<AssetMovement>(): try HoldingExpect.usd("10")])
        #expect(throws: DomainValidationError.invalidValue("movement cost key")) { try scenario.evaluate(input) }
    }

    @Test func adjustmentCostKeyedByADecreaseIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let decrease = try increase(scenario, false)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [decrease],
            adjustmentCosts: [decrease.id: try Money("10", currency: .usd)],
            basisTreatments: [decrease.id: .preserve])
        #expect(throws: DomainValidationError.invalidValue("adjustment cost key")) { try scenario.evaluate(input) }
    }

    @Test func treatmentKeyedByAnUnrelatedActionIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let split = try scenario.action(.split(ratio: HoldingExpect.decimal("2")), day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [split],
            basisTreatments: [split.id: .preserve])
        #expect(throws: DomainValidationError.invalidValue("basis treatment key")) { try scenario.evaluate(input) }
    }

    @Test func treatmentKeyedByAnAdjustmentOfAnotherPositionIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let other = try scenario.sibling(quantity: "5", cost: "50")
        let otherReference = ScopedReference(spaceID: scenario.metadata.spaceID, id: other.id)
        let adjustment = try scenario.action(
            .quantityAdjustment(position: otherReference, increase: false, quantity: HoldingExpect.decimal("1")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
            basisTreatments: [adjustment.id: .preserve])
        #expect(throws: DomainValidationError.invalidValue("basis treatment key")) { try scenario.evaluate(input) }
    }

    @Test func validKeysAreAccepted() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let sale = try scenario.movement(.disposal, "1", day: 2)
        let gain = try increase(scenario, true)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [sale], actions: [gain],
            adjustmentCosts: [gain.id: try Money("10", currency: .usd)],
            movementCosts: [sale.id: try HoldingExpect.usd("10")])
        #expect(try scenario.evaluate(input).value?.quantity == (try HoldingExpect.decimal("5")))
    }

    @Test func suppliedCostsChangeTheCapturedInputs() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let sale = try scenario.movement(.disposal, "1", day: 2)
        let decrease = try increase(scenario, false)
        func inputs(cost: String, treatment: CorporateBasisTreatment) throws -> [CalculationInputRevision] {
            let input = AssetPositionInput(
                position: scenario.position, asset: scenario.assetRecord, movements: [sale], actions: [decrease],
                movementCosts: [sale.id: try HoldingExpect.usd(cost)], basisTreatments: [decrease.id: treatment])
            return try scenario.evaluate(input).context.inputs
        }
        let base = try inputs(cost: "10", treatment: .preserve)
        #expect(base != (try inputs(cost: "11", treatment: .preserve)))
        #expect(base != (try inputs(cost: "10", treatment: .unknown)))
        #expect(base == (try inputs(cost: "10", treatment: .preserve)))
    }
}

struct HoldingCurrentBasisTests {
    @Test func afterADisposalTheHoldingExposesTheReducedBasisAndTheAnchorStaysReadable() throws {
        let scenario = try HoldingScenario(quantity: "10", cost: "100")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [sale],
            movementCosts: [sale.id: try HoldingExpect.usd("40")])
        let holding = try #require(try scenario.evaluate(input).value)
        #expect(holding.currentBasis == (try HoldingExpect.usd("60")))
        #expect(holding.input.position.basis.cost == (try Money("100", currency: .usd)))
    }
}
