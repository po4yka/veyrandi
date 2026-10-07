import Testing
import VeyrandiCore

struct PriceAlignmentTests {
    @Test func cpiUsesTargetOverBase() throws {
        let fixture = try AnalyticsFixture()
        let base = try ConsumerPriceIndex(
            seriesID: "CPI", baseDefinition: "2020=100", geography: "US",
            population: "all", frequency: .monthly, observation: (fixture.range(0, 30), fixture.rational("100")))
        let target = try ConsumerPriceIndex(
            seriesID: "CPI", baseDefinition: "2020=100", geography: "US",
            population: "all", frequency: .monthly, observation: (fixture.range(31, 60), fixture.rational("110")))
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
            population: "all", frequency: .monthly, observation: (fixture.range(0, 30), fixture.rational("100")))
        let target = try ConsumerPriceIndex(
            seriesID: "B", baseDefinition: "2020=100", geography: "US",
            population: "all", frequency: .monthly, observation: (fixture.range(31, 60), fixture.rational("110")))
        let result = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis,
            amount: fixture.money("80"), base: base, target: target)
        #expect(result.value == nil)
        #expect(throws: DomainValidationError.self) {
            try ConsumerPriceIndex(
                seriesID: "A", baseDefinition: "2020=100", geography: "US",
                population: "all", frequency: .monthly, observation: (fixture.range(0, 30), .zero))
        }
    }

    func index(
        _ fixture: AnalyticsFixture, _ first: Int, _ last: Int, _ value: String,
        frequency: CPIObservationFrequency
    ) throws -> ConsumerPriceIndex {
        try ConsumerPriceIndex(
            seriesID: "CPI", baseDefinition: "2020=100", geography: "US",
            population: "all", frequency: frequency, observation: (fixture.range(first, last), fixture.rational(value)))
    }

    @Test func aMonthlyAndAnAnnualObservationAreIncompatible() throws {
        let fixture = try AnalyticsFixture()
        let result = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis, amount: fixture.money("80"),
            base: index(fixture, 0, 30, "100", frequency: .monthly),
            target: index(fixture, 31, 60, "110", frequency: .annual))
        #expect(result.value == nil)
        #expect(result.gaps == ["incompatible CPI"])
        let same = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis, amount: fixture.money("80"),
            base: index(fixture, 0, 30, "100", frequency: .annual),
            target: index(fixture, 31, 60, "110", frequency: .annual))
        #expect(try same.value?.amount.value == fixture.rational("88"))
    }

    @Test func aBasePeriodAfterTheTargetDeflatesToEarlierPrices() throws {
        let fixture = try AnalyticsFixture()
        let result = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis, amount: fixture.money("88"),
            base: index(fixture, 31, 60, "110", frequency: .monthly),
            target: index(fixture, 0, 30, "100", frequency: .monthly))
        #expect(try result.value?.amount.value == fixture.rational("80"))
    }

    func index(_ fixture: AnalyticsFixture, _ first: Int, _ last: Int, _ value: String) throws -> ConsumerPriceIndex {
        try ConsumerPriceIndex(
            seriesID: "CPI", baseDefinition: "2020=100", geography: "US",
            population: "all", frequency: .monthly,
            observation: (fixture.range(first, last), fixture.rational(value)))
    }

    @Test func cpiPeriodsAfterTheCutoffMakeTheAlignmentUnavailable() throws {
        let fixture = try AnalyticsFixture()
        // The fixture cutoff is day 90.
        let futureTarget = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis, amount: fixture.money("80"),
            base: index(fixture, 0, 30, "100"), target: index(fixture, 61, 120, "110"))
        #expect(futureTarget.value == nil)
        #expect(futureTarget.gaps == ["CPI after cutoff"])
        let futureBase = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis, amount: fixture.money("80"),
            base: index(fixture, 61, 120, "100"), target: index(fixture, 0, 30, "110"))
        #expect(futureBase.gaps == ["CPI after cutoff"])
        let onCutoff = try PriceAlignmentEngine.cpi(
            context: fixture.context, current: fixture.context.basis, amount: fixture.money("80"),
            base: index(fixture, 0, 30, "100"), target: index(fixture, 61, 90, "110"))
        #expect(try onCutoff.value?.amount.value == fixture.rational("88"))
    }

    @Test func pppBenchmarkYearsAfterTheCutoffYearMakeTheConversionUnavailable() throws {
        let fixture = try AnalyticsFixture()
        func factor(_ year: Int) throws -> PurchasingPowerFactor {
            try PurchasingPowerFactor(
                currency: .usd, purpose: "household consumption", geography: "US",
                benchmarkYear: year, localPerInternational: fixture.rational("2"))
        }
        let future = try PriceAlignmentEngine.ppp(
            context: fixture.context, current: fixture.context.basis, amount: fixture.money("80"),
            factor: factor(2027), requiredPurpose: "household consumption")
        #expect(future.value == nil)
        #expect(future.gaps == ["PPP after cutoff"])
        for year in [2025, 2026] {
            let allowed = try PriceAlignmentEngine.ppp(
                context: fixture.context, current: fixture.context.basis, amount: fixture.money("80"),
                factor: factor(year), requiredPurpose: "household consumption")
            #expect(try allowed.value?.international.value == fixture.rational("40"))
        }
    }

    @Test func pppRejectsAnAmountInAnotherCurrency() throws {
        let fixture = try AnalyticsFixture()
        let factor = try PurchasingPowerFactor(
            currency: .usd, purpose: "household consumption", geography: "US",
            benchmarkYear: 2026, localPerInternational: fixture.rational("2"))
        #expect(throws: DomainValidationError.self) {
            try PriceAlignmentEngine.ppp(
                context: fixture.context, current: fixture.context.basis,
                amount: Money("80", currency: .eur), factor: factor, requiredPurpose: "household consumption")
        }
    }
}
