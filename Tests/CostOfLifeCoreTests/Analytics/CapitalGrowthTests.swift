import CostOfLifeCore
import Testing

struct CapitalGrowthTests {
    @Test func inflationSeparatesRealAndNominalCapital() throws {
        let fixture = try AnalyticsFixture()
        let period = try CapitalGrowthPeriod(
            date: fixture.day.adding(days: 365), returnRate: fixture.rational("0.1"),
            inflationRate: fixture.rational("0.1"),
            flows: CapitalGrowthFlows(beginning: fixture.money("0"), ending: fixture.money("0")),
            costs: CapitalGrowthCosts(fixedFee: fixture.money("0"), feeRate: .zero, taxRateOnPositiveGain: .zero))
        let result = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day, periods: [period])
        #expect(try result.value?.path.last?.nominal.value == fixture.rational("110"))
        #expect(try result.value?.path.last?.real.value == fixture.rational("100"))
    }
    @Test func explicitFlowTimingFeesAndUserTaxRemainExact() throws {
        let fixture = try AnalyticsFixture()
        let period = try CapitalGrowthPeriod(
            date: fixture.day.adding(days: 30), returnRate: fixture.rational("0.1"),
            inflationRate: .zero,
            flows: CapitalGrowthFlows(beginning: fixture.money("100"), ending: fixture.money("100")),
            costs: CapitalGrowthCosts(
                fixedFee: fixture.money("1"), feeRate: fixture.rational("0.01"),
                taxRateOnPositiveGain: fixture.rational("0.2")))
        let result = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day, periods: [period])
        #expect(try result.value?.path.last?.nominal.value == fixture.rational("313.44"))
        #expect(try result.value?.path.last?.fees.value == fixture.rational("3.2"))
        #expect(try result.value?.path.last?.tax.value == fixture.rational("3.36"))
    }

    @Test func emptyScenarioAndUnfundedWithdrawalAreDistinct() throws {
        let fixture = try AnalyticsFixture()
        let empty = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day, periods: [])
        #expect(empty.value?.path.isEmpty == true)
        let period = try CapitalGrowthPeriod(
            date: fixture.day.adding(days: 30), returnRate: .zero, inflationRate: .zero,
            flows: CapitalGrowthFlows(beginning: fixture.money("-101"), ending: fixture.money("0")),
            costs: CapitalGrowthCosts(fixedFee: fixture.money("0"), feeRate: .zero, taxRateOnPositiveGain: .zero))
        #expect(throws: DomainValidationError.self) {
            try CapitalGrowthEngine.simulate(
                context: fixture.context, current: fixture.context.basis,
                initial: fixture.money("100"), start: fixture.day, periods: [period])
        }
    }

}
