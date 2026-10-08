import Testing
import VeyrandiCore

struct HoldingSameDayActionTests {
    /// The distribution is of the asset held at the start of the date, so the record IDs do not decide if it counts.
    @Test(arguments: [true, false])
    func distributionOnTheConversionDateCountsInEitherIDOrder(distributionFirst: Bool) throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "100")
        let target = ScopedReference<Asset>(spaceID: scenario.metadata.spaceID, id: EntityID())
        let conversion = try scenario.action(
            .conversion(target: target, ratio: HoldingExpect.decimal("2")), day: 2,
            id: EntityID(HistoryScenario.uuid(distributionFirst ? 2 : 1)))
        let distribution = try scenario.action(
            .distribution(perUnit: Money("1", currency: .usd)), day: 2,
            id: EntityID(HistoryScenario.uuid(distributionFirst ? 1 : 2)))
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [conversion, distribution],
            basisTreatments: [conversion.id: .preserve])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("6")))
        #expect(
            result.value?.distributions
                == [HoldingDistribution(date: try CapitalCalculationFixture.date(2), value: try HoldingExpect.usd("3"))]
        )
    }
}
