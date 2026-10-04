import CostOfLifeCore
import Testing

struct PortfolioReturnTests {
    @Test func contributionsAreNotInvestmentGain() throws {
        let fixture = try AnalyticsFixture()
        let periods = try [
            PortfolioReturnPeriod(
                range: fixture.range(0, 1), opening: fixture.money("100"),
                closingBeforeFlow: fixture.money("110"), externalFlowAfter: fixture.money("90")),
            PortfolioReturnPeriod(
                range: fixture.range(1, 2), opening: fixture.money("200"),
                closingBeforeFlow: fixture.money("240"), externalFlowAfter: fixture.money("0")),
        ]
        let result = try PortfolioReturnEngine.timeWeighted(
            context: fixture.context,
            current: fixture.context.basis, periods: periods)
        #expect(try result.value?.returnRatio == fixture.rational("0.32"))
        #expect(result.value?.growthFactors.count == 2)
    }
    @Test func uncertainResidualUsesAnAssertedDerivativeBound() throws {
        let fixture = try AnalyticsFixture()
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.2)),
            tolerance: NumericalTolerance(absolute: 0.000001, relative: 0), normalizedEvaluationError: 1e-12,
            monotonicDerivativeLowerBound: AnalyticScalar(0.5))
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: fixture.context, current: fixture.context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
                InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("110")),
            ], policy: policy)
        guard case .conditionallyUnique(let root) = result.value?.outcome else {
            Issue.record("A conventional return with a bounded residual must converge")
            return
        }
        #expect(abs(root.value.rawValue - 0.1) <= root.absoluteError)
        #expect(root.absoluteError < 0.000001)
    }

    @Test func missingValuationAndMismatchedFlowAreExplicit() throws {
        let fixture = try AnalyticsFixture()
        let missing = try PortfolioReturnPeriod(
            range: fixture.range(0, 1), opening: nil,
            closingBeforeFlow: fixture.money("100"), externalFlowAfter: fixture.money("0"))
        let unavailable = try PortfolioReturnEngine.timeWeighted(
            context: fixture.context,
            current: fixture.context.basis, periods: [missing])
        #expect(unavailable.value == nil)
        #expect(unavailable.gaps == ["missing valuation"])
        let first = try PortfolioReturnPeriod(
            range: fixture.range(0, 1), opening: fixture.money("100"),
            closingBeforeFlow: fixture.money("110"), externalFlowAfter: fixture.money("90"))
        let second = try PortfolioReturnPeriod(
            range: fixture.range(1, 2), opening: fixture.money("201"),
            closingBeforeFlow: fixture.money("240"), externalFlowAfter: fixture.money("0"))
        #expect(throws: DomainValidationError.self) {
            try PortfolioReturnEngine.timeWeighted(
                context: fixture.context, current: fixture.context.basis,
                periods: [first, second])
        }
    }

    @Test func nonconventionalSignsCannotClaimUniqueReturn() throws {
        let fixture = try AnalyticsFixture()
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(1)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let flows = try [
            InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
            InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("230")),
            InvestorCashFlow(date: fixture.day.adding(days: 730), amount: fixture.money("-132")),
        ]
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: fixture.context, current: fixture.context.basis,
            flows: flows, policy: policy)
        #expect(result.value?.outcome == .ambiguousSignPattern)
    }

    @Test func noBracketAndUncertainEvaluationRetainFailure() throws {
        let fixture = try AnalyticsFixture()
        let flows = try [
            InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
            InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("110")),
        ]
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0.2), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: fixture.context, current: fixture.context.basis,
            flows: flows, policy: policy)
        guard case .numericalFailure(.noSignBracket(let evidence)) = result.value?.outcome else {
            Issue.record("No sign bracket must remain explicit")
            return
        }
        #expect(evidence.evaluations == 2)
        let uncertain = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.2)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let failure = try PortfolioReturnEngine.moneyWeighted(
            context: fixture.context, current: fixture.context.basis,
            flows: flows, policy: uncertain)
        guard case .numericalFailure(.uncertainEvaluation) = failure.value?.outcome else {
            Issue.record("An uncertain residual without a derivative assertion must remain a failure")
            return
        }
    }

    @Test func sameDayFlowsAreAggregatedBeforeSignClassification() throws {
        let fixture = try AnalyticsFixture()
        let flows = try [
            InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
            InvestorCashFlow(date: fixture.day, amount: fixture.money("20")),
            InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("88")),
        ]
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: fixture.context, current: fixture.context.basis,
            flows: flows, policy: policy)
        guard case .conditionallyUnique(let root) = result.value?.outcome else {
            Issue.record("A conventional annual cash flow must converge")
            return
        }
        #expect(root.finalBracket.contains(try AnalyticScalar(0.1)))
        #expect(result.value?.yearFractionDenominator == 365)
    }

}
