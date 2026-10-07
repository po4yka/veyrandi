import Testing
import VeyrandiCore

struct HoldingSplitRatioTests {
    @Test func reverseSplitWithAFiniteRatioKeepsTheBasis() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30")
        let split = try scenario.action(.split(ratio: HoldingExpect.decimal("0.5")), day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, actions: [split]))
        #expect(result.value?.quantity == (try HoldingExpect.decimal("1.5")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("30")))
        #expect(result.gaps.isEmpty)
    }

    @Test func nonTerminatingRatioFailsWithAPrecisionLoss() throws {
        let scenario = try HoldingScenario(quantity: "9", cost: "90")
        let ratio = try HoldingExpect.decimal("0.33333333333333333333333333333333333333")
        let split = try scenario.action(.split(ratio: ratio), day: 2)
        #expect(throws: DomainValidationError.precisionLoss) {
            try scenario.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, actions: [split]))
        }
    }

    @Test func reverseSplitOfOneThirdUsesAQuantityAdjustmentDecrease() throws {
        let scenario = try HoldingScenario(quantity: "9", cost: "90")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: false, quantity: HoldingExpect.decimal("6")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
            basisTreatments: [adjustment.id: .preserve])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("3")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("90")))
    }
}
