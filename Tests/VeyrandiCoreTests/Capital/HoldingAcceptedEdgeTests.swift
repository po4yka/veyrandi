import Foundation
import Testing
import VeyrandiCore

struct HoldingAcceptedEdgeTests {
    @Test func zeroOwnershipValuesToZeroWithAQuote() throws {
        let scenario = try HoldingScenario(quantity: "10", cost: "100", ownership: "0")
        let context = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(2))
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord),
                context: context, currentBasis: context.basis
            ).value)
        let quote = try PriceObservation(
            metadata: scenario.metadata, asset: scenario.asset,
            basis: PriceBasis(
                unitPrice: Money("50", currency: .usd), financialDate: CapitalCalculationFixture.date(),
                observedAt: Date(timeIntervalSince1970: 1), origin: .manual))
        let result = try ValuationEngine.evaluate(
            holding: holding, quotes: [quote],
            policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)),
            context: context, currentBasis: context.basis)
        #expect(result.value?.reportingValue == (try HoldingExpect.usd("0")))
        #expect(result.gaps.isEmpty)
    }

    @Test func zeroQuantityValuesToZeroWithoutAQuoteOrGap() throws {
        let scenario = try HoldingScenario(quantity: "0", cost: "50")
        let context = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(2))
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord),
                context: context, currentBasis: context.basis
            ).value)
        let result = try ValuationEngine.evaluate(
            holding: holding, quotes: [], policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)),
            context: context, currentBasis: context.basis)
        #expect(result.gaps.isEmpty)
        #expect(result.value?.quote == nil)
        #expect(result.value?.originalValue == (try HoldingExpect.usd("0")))
        #expect(result.value?.reportingValue == (try HoldingExpect.usd("0")))
    }

    @Test func zeroOwnershipValuesToZeroWithoutAQuoteOrGap() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "100", ownership: "0")
        let context = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(2))
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord),
                context: context, currentBasis: context.basis
            ).value)
        let result = try ValuationEngine.evaluate(
            holding: holding, quotes: [], policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)),
            context: context, currentBasis: context.basis)
        #expect(result.gaps.isEmpty)
        #expect(result.value?.quote == nil)
        #expect(result.value?.reportingValue == (try HoldingExpect.usd("0")))
    }

    @Test func zeroQuantityPositionKeepsItsCostUntilALaterAcquisitionSetsANewBasis() throws {
        let scenario = try HoldingScenario(quantity: "0", cost: "50")
        let acquisition = try scenario.movement(.acquisition, "2", day: 3)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition],
            movementCosts: [acquisition.id: try HoldingExpect.usd("30")])
        let before = try scenario.evaluate(input, cutoffDay: 2)
        #expect(before.value?.quantity == (try HoldingExpect.decimal("0")))
        #expect(before.value?.currentBasis == (try HoldingExpect.usd("50")))
        let after = try scenario.evaluate(input, cutoffDay: 3)
        #expect(after.value?.quantity == (try HoldingExpect.decimal("2")))
        #expect(after.value?.currentBasis == (try HoldingExpect.usd("30")))
        #expect(after.gaps.isEmpty)
    }
}
