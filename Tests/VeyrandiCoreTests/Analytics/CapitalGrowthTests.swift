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

    private func period(
        _ fixture: AnalyticsFixture, day: Int, beginning: String = "0", fixedFee: String = "0",
        currency: Currency = .usd
    ) throws -> CapitalGrowthPeriod {
        try CapitalGrowthPeriod(
            date: fixture.day.adding(days: day), returnRate: .zero, inflationRate: .zero,
            flows: CapitalGrowthFlows(
                beginning: Money(beginning, currency: currency), ending: Money("0", currency: currency)),
            costs: CapitalGrowthCosts(
                fixedFee: Money(fixedFee, currency: currency), feeRate: .zero, taxRateOnPositiveGain: .zero))
    }

    @Test func emptyScenarioAndUnfundedWithdrawalAreDistinct() throws {
        let fixture = try AnalyticsFixture()
        let empty = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day, periods: [])
        #expect(empty.value?.path.isEmpty == true)
        #expect(empty.value?.depletion == nil)
        #expect(empty.gaps.isEmpty)
        let depleted = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day,
            periods: [period(fixture, day: 30, beginning: "-101")])
        #expect(depleted.value?.path.isEmpty == true)
        #expect(depleted.value?.depletion?.cause == .withdrawal)
        #expect(depleted.value?.depletion?.periodIndex == 0)
        let thirtieth = try fixture.day.adding(days: 30)
        #expect(depleted.value?.depletion?.date == thirtieth)
        #expect(depleted.gaps == ["withdrawal exceeds capital: period 1"])
    }

    @Test func costsThatExceedCapitalStopThePathAndKeepEarlierPeriods() throws {
        let fixture = try AnalyticsFixture()
        let periods = try (1...4).map { try period(fixture, day: $0, fixedFee: "30") }
        let result = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day, periods: periods)
        let expected = try ["70", "40", "10"].map { try fixture.rational($0) }
        #expect(result.value?.path.map(\.nominal.value) == expected)
        #expect(result.value?.depletion?.cause == .costs)
        #expect(result.value?.depletion?.periodIndex == 3)
        #expect(result.gaps == ["costs exceed capital: period 4"])
    }

    @Test func aRepeatedDateIsStillInvalidInput() throws {
        let fixture = try AnalyticsFixture()
        let periods = try [period(fixture, day: 1), period(fixture, day: 1)]
        #expect(throws: DomainValidationError.self) {
            try CapitalGrowthEngine.simulate(
                context: fixture.context, current: fixture.context.basis,
                initial: fixture.money("100"), start: fixture.day, periods: periods)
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

    private func scenario(
        _ fixture: AnalyticsFixture, initial: Money? = nil, start: Int = 0, days: [Int] = [1, 2],
        beginning: String = "0"
    ) throws -> FinancialCalculationResult<CapitalGrowthScenario> {
        let initial = try initial ?? fixture.money("100")
        let periods = try days.map {
            try period(fixture, day: $0, beginning: beginning, currency: initial.currency)
        }
        return try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: initial, start: fixture.day.adding(days: start), periods: periods)
    }

    private func compare(
        _ fixture: AnalyticsFixture, _ left: FinancialCalculationResult<CapitalGrowthScenario>,
        _ right: FinancialCalculationResult<CapitalGrowthScenario>
    ) throws -> FinancialCalculationResult<CapitalGrowthComparison> {
        try CapitalGrowthEngine.compare(
            context: fixture.context, current: fixture.context.basis, left: left, right: right)
    }

    @Test func alignedScenariosGiveNominalDifferencesPerDate() throws {
        let fixture = try AnalyticsFixture()
        let result = try compare(
            fixture, scenario(fixture, beginning: "10"), scenario(fixture, initial: fixture.money("90")))
        // Left: 100 + 10 = 110, then 120. Right: 90, then 90.
        let expected = try ["20", "30"].map { try fixture.rational($0) }
        #expect(result.value?.nominalDifferences.map(\.value) == expected)
        #expect(result.gaps.isEmpty)
    }

    @Test func unalignedScenariosAreReportedAsAGap() throws {
        let fixture = try AnalyticsFixture()
        let base = try scenario(fixture)
        let otherDates = try scenario(fixture, days: [1, 3])
        let otherStart = try scenario(fixture, start: -1)
        let otherCurrency = try scenario(fixture, initial: Money("100", currency: .eur))
        for other in [otherDates, otherStart, otherCurrency] {
            let result = try compare(fixture, base, other)
            #expect(result.value == nil)
            #expect(result.gaps == ["unaligned scenarios"])
        }
    }

    @Test func aDepletedScenarioIsNeverComparedAsIfItWereAligned() throws {
        let fixture = try AnalyticsFixture()
        let initial = try fixture.money("100")
        func simulate(_ periods: [CapitalGrowthPeriod]) throws -> FinancialCalculationResult<CapitalGrowthScenario> {
            try CapitalGrowthEngine.simulate(
                context: fixture.context, current: fixture.context.basis,
                initial: initial, start: fixture.day, periods: periods)
        }
        // The first scenario is depleted in its second period, so its path ends on day 1, like the second one.
        let depleted = try simulate([period(fixture, day: 1), period(fixture, day: 2, beginning: "-101")])
        let truncated = try simulate([period(fixture, day: 1)])
        #expect(depleted.value?.depletion?.periodIndex == 1)
        #expect(truncated.value?.depletion == nil)
        for (left, right) in [(depleted, truncated), (truncated, depleted), (depleted, depleted)] {
            let result = try compare(fixture, left, right)
            #expect(result.value == nil)
            #expect(result.gaps == ["depleted scenario"])
        }
    }

    @Test func aLossPeriodPaysNoTaxAndANegativeReturnReducesCapital() throws {
        let fixture = try AnalyticsFixture()
        let loss = try CapitalGrowthPeriod(
            date: fixture.day.adding(days: 1), returnRate: fixture.rational("-0.2"), inflationRate: .zero,
            flows: CapitalGrowthFlows(beginning: fixture.money("0"), ending: fixture.money("0")),
            costs: CapitalGrowthCosts(
                fixedFee: fixture.money("0"), feeRate: .zero, taxRateOnPositiveGain: fixture.rational("0.3")))
        let result = try CapitalGrowthEngine.simulate(
            context: fixture.context, current: fixture.context.basis,
            initial: fixture.money("100"), start: fixture.day, periods: [loss])
        #expect(try result.value?.path.last?.nominal.value == fixture.rational("80"))
        #expect(result.value?.path.last?.tax.value.isZero == true)
    }
}
