import CostOfLifeCore
import Testing

struct PriceAlignmentTests {
    @Test func cpiUsesTargetOverBase() throws {
        let fixture = try AnalyticsFixture()
        let base = try ConsumerPriceIndex(
            seriesID: "CPI", baseDefinition: "2020=100", geography: "US",
            population: "all", observation: (fixture.range(0, 30), fixture.rational("100")))
        let target = try ConsumerPriceIndex(
            seriesID: "CPI", baseDefinition: "2020=100", geography: "US",
            population: "all", observation: (fixture.range(31, 60), fixture.rational("110")))
        let result = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis,
            amount: fixture.money("80"), base: base, target: target)
        #expect(try result.value?.amount.value == fixture.rational("88"))
    }
    @Test func pppKeepsPurposeAndCannotUseMarketExchangeParity() throws {
        let fixture = try AnalyticsFixture()
        let factor = try PurchasingPowerFactor(
            currency: .usd, purpose: "household consumption", geography: "US",
            benchmarkYear: 2026, localPerInternational: fixture.rational("2"))
        let result = try PriceAlignmentEngine.ppp(
            context: fixture.context, current: fixture.context.basis,
            amount: fixture.money("80"), factor: factor, requiredPurpose: "household consumption")
        #expect(try result.value?.international.value == fixture.rational("40"))
        #expect(result.value?.factor == factor)
        let unavailable = try PriceAlignmentEngine.ppp(
            context: fixture.context, current: fixture.context.basis,
            amount: fixture.money("80"), factor: factor, requiredPurpose: "GDP")
        #expect(unavailable.value == nil)
    }

    @Test func cpiRequiresCompatibleSeriesAndPositiveIndices() throws {
        let fixture = try AnalyticsFixture()
        let base = try ConsumerPriceIndex(
            seriesID: "A", baseDefinition: "2020=100", geography: "US",
            population: "all", observation: (fixture.range(0, 30), fixture.rational("100")))
        let target = try ConsumerPriceIndex(
            seriesID: "B", baseDefinition: "2020=100", geography: "US",
            population: "all", observation: (fixture.range(31, 60), fixture.rational("110")))
        let result = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis,
            amount: fixture.money("80"), base: base, target: target)
        #expect(result.value == nil)
        #expect(throws: DomainValidationError.self) {
            try ConsumerPriceIndex(
                seriesID: "A", baseDefinition: "2020=100", geography: "US",
                population: "all", observation: (fixture.range(0, 30), .zero))
        }
    }

}
