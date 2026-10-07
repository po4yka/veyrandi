import Testing
import VeyrandiCore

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

    @Test func longMonthlyScenariosReachTheDocumentedPeriodLimit() throws {
        let fixture = try AnalyticsFixture()
        for count in [480, 4096] {
            let periods = try (1...count).map { index in
                try CapitalGrowthPeriod(
                    date: fixture.day.adding(days: index), returnRate: fixture.rational("0.00417"),
                    inflationRate: fixture.rational("0.002"),
                    flows: CapitalGrowthFlows(beginning: fixture.money("100"), ending: fixture.money("0")),
                    costs: CapitalGrowthCosts(
                        fixedFee: fixture.money("0"), feeRate: fixture.rational("0.001"),
                        taxRateOnPositiveGain: fixture.rational("0.15")))
            }
            let result = try CapitalGrowthEngine.simulate(
                context: fixture.context, current: fixture.context.basis,
                initial: fixture.money("10000"), start: fixture.day, periods: periods)
            #expect(result.value?.path.count == count)
            #expect(result.value?.path.last?.stateRounded == true)
            #expect(result.value?.path.last?.nominal.value.isPositive == true)
        }
    }

    @Test func aTerminatingProductIsNeverRounded() throws {
        let fixture = try AnalyticsFixture()
        let periods = try [("0.1", 1), ("0.05", 2)].map { rate, day in
            try CapitalGrowthPeriod(
                date: fixture.day.adding(days: day), returnRate: fixture.rational(rate), inflationRate: .zero,
                flows: CapitalGrowthFlows(beginning: fixture.money("0"), ending: fixture.money("0")),
                costs: CapitalGrowthCosts(fixedFee: fixture.money("0"), feeRate: .zero, taxRateOnPositiveGain: .zero))
        }
        let result = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day, periods: periods)
        #expect(try result.value?.path.last?.nominal.value == fixture.rational("115.5"))
        #expect(result.value?.path.contains { $0.stateRounded } == false)
        #expect(result.value?.quantization.scale == 20)
        #expect(result.value?.quantization.rounding == .halfEven)
    }
}
