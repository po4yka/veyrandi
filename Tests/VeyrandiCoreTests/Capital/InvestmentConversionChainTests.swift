import Testing
import VeyrandiCore

/// N12: a holding after a conversion follows the later actions and the price of its new asset.
struct InvestmentConversionChainTests {
    @Test func aConvertedHoldingFollowsItsNewAsset() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30")
        let targetRecord = try CapitalCalculationFixture.assetRecord(scenario.metadata)
        let target = ScopedReference<Asset>(spaceID: scenario.metadata.spaceID, id: targetRecord.id)
        let conversion = try scenario.action(.conversion(target: target, ratio: HoldingExpect.decimal("2")), day: 2)
        func targetSplit(day: Int) throws -> CorporateAction {
            try CorporateAction(
                metadata: scenario.metadata, asset: target, date: CapitalCalculationFixture.date(day),
                kind: .split(ratio: HoldingExpect.decimal("5")))
        }
        // A split of the target before the conversion is not history of this holding.
        let earlier = try targetSplit(day: 1)
        let later = try targetSplit(day: 3)
        let source = try InvestmentAsset(asset: scenario.assetRecord, actions: [conversion])
        let converted = try InvestmentAsset(asset: targetRecord, actions: [earlier, later])
        let plan = try InvestmentHoldingPlan(
            position: scenario.position, costCurrency: .usd,
            records: .init(basisTreatments: [conversion.id: .preserve]))
        let assets = [source, converted]

        #expect(plan.chainActions(asset: source, assets: assets).map(\.id) == [conversion.id, later.id])
        #expect(plan.chainActions(asset: source, assets: [source]).map(\.id) == [conversion.id])

        let input = plan.holdingInput(asset: source, assets: assets, events: [], units: [])
        // The holding input also keeps the earlier split of the target: a valuation must not use an older quote.
        #expect(Set(input.actions.map(\.id)) == [conversion.id, earlier.id, later.id])
        let holding = try #require(try scenario.evaluate(input).value)
        #expect(holding.asset == target)
        #expect(holding.quantity == (try HoldingExpect.decimal("30")))
        #expect(holding.pricedAsset(source: source, assets: assets) == converted)
        #expect(holding.pricedAsset(source: source, assets: [source]) == source)
        #expect(
            plan.costInput(asset: source, assets: assets, events: [], units: []).actions.map(\.id)
                == [conversion.id, later.id])
    }

    @Test func anAssetBringsNoActionsFromAfterItConvertsAway() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30")
        let targetRecord = try CapitalCalculationFixture.assetRecord(scenario.metadata)
        let target = ScopedReference<Asset>(spaceID: scenario.metadata.spaceID, id: targetRecord.id)
        func targetAction(_ kind: CorporateActionKind, day: Int) throws -> CorporateAction {
            try CorporateAction(
                metadata: scenario.metadata, asset: target, date: CapitalCalculationFixture.date(day), kind: kind)
        }
        let split = CorporateActionKind.split(ratio: try HoldingExpect.decimal("2"))
        let away = try scenario.action(.conversion(target: target, ratio: HoldingExpect.decimal("1")), day: 2)
        let back = try targetAction(.conversion(target: scenario.asset, ratio: HoldingExpect.decimal("1")), day: 4)
        let unrelated = try targetAction(split, day: 5)
        let whileAway = try scenario.action(split, day: 3)
        let afterReturn = try scenario.action(split, day: 6)
        let source = try InvestmentAsset(asset: scenario.assetRecord, actions: [away, whileAway, afterReturn])
        let other = try InvestmentAsset(asset: targetRecord, actions: [back, unrelated])
        let plan = try InvestmentHoldingPlan(position: scenario.position, costCurrency: .usd, records: .init())
        #expect(
            plan.chainActions(asset: source, assets: [source, other]).map(\.id)
                == [away.id, back.id, afterReturn.id])
    }
}
