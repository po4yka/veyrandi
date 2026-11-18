import Foundation
import Testing
import VeyrandiCore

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
        #expect(result.value?.wasQuantized == false)
        #expect(result.value?.quantization.scale == 20)
        #expect(result.value?.quantization.rounding == .halfEven)
    }

    /// Periods with 2-decimal valuations and a 100.00 contribution after each one.
    typealias FlowedHistory = (periods: [PortfolioReturnPeriod], factors: [Double])
    func flowedPeriods(count: Int, growthPerMille: (Int) -> Int, fixture: AnalyticsFixture) throws -> FlowedHistory {
        func money(_ cents: Int) throws -> Money {
            try Money("\(cents / 100).\(String(format: "%02d", cents % 100))", currency: .usd)
        }
        var periods: [PortfolioReturnPeriod] = []
        var factors: [Double] = []
        var opening = 100_000
        for index in 0..<count {
            let closing = opening + opening * growthPerMille(index) / 1000
            periods.append(
                try PortfolioReturnPeriod(
                    range: fixture.range(index, index + 1), opening: money(opening),
                    closingBeforeFlow: money(closing), externalFlowAfter: money(10_000)))
            factors.append(Double(closing) / Double(opening))
            opening = closing + 10_000
        }
        return (periods, factors)
    }

    @Test(arguments: [(1_500, 3), (4_096, 1)])
    func longFlowedHistoriesReachThePeriodLimit(count: Int, growthBase: Int) throws {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 5_000)
        let input = try flowedPeriods(count: count, growthPerMille: { growthBase + $0 % 4 }, fixture: fixture)
        let result = try PortfolioReturnEngine.timeWeighted(
            context: context, current: context.basis, periods: input.periods)
        let value = try #require(result.value)
        #expect(value.growthFactors.count == count)
        #expect(value.wasQuantized)
        let product = input.factors.reduce(1, *)
        let ratio = try #require(Double(value.returnRatio.quantized(using: value.quantization).value.canonicalString))
        #expect(abs(ratio - (product - 1)) <= 1e-9 * product)
    }
    func derivativeBoundEstimate(first: String, second: String, bound: Double) throws -> RootEstimate {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 2 * 365)
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.2)),
            tolerance: NumericalTolerance(absolute: 0.000001, relative: 0), normalizedEvaluationError: 1e-12,
            derivativeMagnitudeLowerBound: AnalyticScalar(bound))
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: fixture.money(first)),
                InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money(second)),
            ], policy: policy)
        guard case .conditionallyUnique(let root) = result.value?.outcome else {
            Issue.record("A conventional return with a bounded residual must converge")
            throw DomainValidationError.invalidValue("no root")
        }
        return root
    }

    @Test func uncertainResidualUsesAnAssertedDerivativeBound() throws {
        let root = try derivativeBoundEstimate(first: "-100", second: "110", bound: 0.5)
        #expect(abs(root.value.rawValue - 0.1) <= root.absoluteError)
        #expect(root.absoluteError < 0.000001)
    }

    @Test func aNegativeFirstAndAPositiveFirstPatternGiveTheSameEstimate() throws {
        let negativeFirst = try derivativeBoundEstimate(first: "-100", second: "110", bound: 0.5)
        let positiveFirst = try derivativeBoundEstimate(first: "100", second: "-110", bound: 0.5)
        #expect(positiveFirst.value == negativeFirst.value)
        #expect(positiveFirst.finalBracket == negativeFirst.finalBracket)
    }

    @Test(arguments: [0.0, -0.5])
    func aNonpositiveDerivativeMagnitudeBoundIsRejected(bound: Double) throws {
        let tolerance = try NumericalTolerance(absolute: 1e-8, relative: 0)
        let bracket = try NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(1))
        #expect(throws: AnalyticError.invalidDerivativeBound) {
            try MoneyWeightedPolicy(
                bracket: bracket, tolerance: tolerance, normalizedEvaluationError: 1e-12,
                derivativeMagnitudeLowerBound: AnalyticScalar(bound))
        }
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
        let context = try fixture.context(cutoffDay: 2 * 365)
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(1)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let flows = try [
            InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
            InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("230")),
            InvestorCashFlow(date: fixture.day.adding(days: 730), amount: fixture.money("-132")),
        ]
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: flows, policy: policy)
        #expect(result.value?.outcome == .ambiguousSignPattern)
    }

    @Test func noBracketAndUncertainEvaluationRetainFailure() throws {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 2 * 365)
        let flows = try [
            InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
            InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("110")),
        ]
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0.2), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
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
            context: context, current: context.basis,
            flows: flows, policy: uncertain)
        guard case .numericalFailure(.uncertainEvaluation) = failure.value?.outcome else {
            Issue.record("An uncertain residual without a derivative assertion must remain a failure")
            return
        }
    }

    @Test func longHorizonUnderflowReportsTheNonfiniteCause() throws {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 160 * 365)
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(-0.999), upper: AnalyticScalar(0.2)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
                InvestorCashFlow(date: fixture.day.adding(days: 160 * 365), amount: fixture.money("110")),
            ], policy: policy)
        guard case .numericalFailure(.evaluationFailed(let evidence)) = result.value?.outcome else {
            Issue.record("A power term that overflows at the lower bound must fail the evaluation")
            return
        }
        #expect(evidence.cause == .nonfiniteValue)
        #expect(evidence.evaluations == 1)
    }

    @Test func sameDayFlowsAreAggregatedBeforeSignClassification() throws {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 2 * 365)
        let flows = try [
            InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
            InvestorCashFlow(date: fixture.day, amount: fixture.money("20")),
            InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("88")),
        ]
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: flows, policy: policy)
        guard case .conditionallyUnique(let root) = result.value?.outcome else {
            Issue.record("A conventional annual cash flow must converge")
            return
        }
        #expect(root.finalBracket.contains(try AnalyticScalar(0.1)))
        #expect(result.value?.yearFractionDenominator == 365)
    }

}

extension PortfolioReturnTests {
    @Test func returnCalculationsApplyTheCapturedExchangeFreshnessPolicy() throws {
        let fixture = try AnalyticsFixture()
        let end = try fixture.day.adding(days: 365)
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1"),
            provenance: RateProvenance(source: "manual", date: fixture.day, manualOverride: true))
        let context = try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: end, reportingCurrency: .usd, rates: [rate]
        )
        .applying(exchangePolicy: ExchangeSelectionPolicy(maximumAgeDays: 1))
        let period = try PortfolioReturnPeriod(
            range: FinancialDateRange(start: fixture.day, end: end),
            opening: Money("100", currency: .eur), closingBeforeFlow: Money("110", currency: .eur),
            externalFlowAfter: Money("0", currency: .eur))
        let twr = try PortfolioReturnEngine.timeWeighted(context: context, current: context.basis, periods: [period])
        #expect(twr.value == nil)
        #expect(twr.gaps == ["valuation FX"])
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let mwr = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: Money("-100", currency: .eur)),
                InvestorCashFlow(date: end, amount: Money("110", currency: .eur)),
            ], policy: policy)
        #expect(mwr.value == nil)
        #expect(mwr.gaps == ["cash flow FX"])
    }

    @Test func theMoneyWeightedPolicyNeedsAnAbsoluteBudgetForRootsAtZero() throws {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 2 * 365)
        let bracket = try NumericalInterval(lower: AnalyticScalar(-0.3), upper: AnalyticScalar(0.5))
        #expect(throws: AnalyticError.invalidTolerance) {
            try MoneyWeightedPolicy(
                bracket: bracket, tolerance: NumericalTolerance(absolute: 0, relative: 1e-8),
                normalizedEvaluationError: 1e-12)
        }
        let policy = try MoneyWeightedPolicy(
            bracket: bracket, tolerance: NumericalTolerance(absolute: 1e-8, relative: 0),
            normalizedEvaluationError: 1e-12, derivativeMagnitudeLowerBound: AnalyticScalar(0.5))
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: fixture.money("-100")),
                InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("100")),
            ], policy: policy)
        guard case .conditionallyUnique(let root) = result.value?.outcome else {
            Issue.record("A zero return with an absolute budget must converge")
            return
        }
        #expect(abs(root.value.rawValue) <= 1e-8)
    }

    @Test func aPeriodAfterTheCutoffIsReportedBeforeAMissingRateOfAnEarlierPeriod() throws {
        let fixture = try AnalyticsFixture()
        let middle = try fixture.day.adding(days: 10)
        let context = try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: middle, reportingCurrency: .usd, rates: [])
        func period(_ start: FinancialDate, _ end: FinancialDate) throws -> PortfolioReturnPeriod {
            try PortfolioReturnPeriod(
                range: FinancialDateRange(start: start, end: end), opening: Money("100", currency: .eur),
                closingBeforeFlow: Money("100", currency: .eur), externalFlowAfter: Money("0", currency: .eur))
        }
        let unrated = try period(fixture.day, middle)
        let future = try period(middle, middle.adding(days: 10))
        let twr = try PortfolioReturnEngine.timeWeighted(
            context: context, current: context.basis, periods: [unrated, future])
        #expect(twr.value == nil)
        #expect(twr.gaps == ["valuation after cutoff"])
        let rateOnly = try PortfolioReturnEngine.timeWeighted(
            context: context, current: context.basis, periods: [unrated])
        #expect(rateOnly.gaps == ["valuation FX"])
    }

    @Test func returnsAreUnavailableAfterTheCutoffInTheReportingCurrency() throws {
        let fixture = try AnalyticsFixture()
        let future = try PortfolioReturnPeriod(
            range: fixture.range(0, 100), opening: fixture.money("100"),
            closingBeforeFlow: fixture.money("110"), externalFlowAfter: fixture.money("0"))
        let twr = try PortfolioReturnEngine.timeWeighted(
            context: fixture.context, current: fixture.context.basis, periods: [future])
        #expect(twr.value == nil)
        #expect(twr.gaps == ["valuation after cutoff"])
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let mwr = try PortfolioReturnEngine.moneyWeighted(
            context: fixture.context, current: fixture.context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day.adding(days: 90), amount: fixture.money("-100")),
                InvestorCashFlow(date: fixture.day.adding(days: 90 + 365), amount: fixture.money("110")),
            ], policy: policy)
        #expect(mwr.value == nil)
        #expect(mwr.gaps == ["cash flow after cutoff"])
    }

    @Test func dataOnTheCutoffAndForeignDataBeforeItStayAvailable() throws {
        let fixture = try AnalyticsFixture()
        let onCutoff = try PortfolioReturnPeriod(
            range: fixture.range(0, 90), opening: fixture.money("100"),
            closingBeforeFlow: fixture.money("110"), externalFlowAfter: fixture.money("0"))
        let twr = try PortfolioReturnEngine.timeWeighted(
            context: fixture.context, current: fixture.context.basis, periods: [onCutoff])
        #expect(try twr.value?.returnRatio == fixture.rational("0.1"))
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1"),
            provenance: RateProvenance(source: "manual", date: fixture.day, manualOverride: true))
        let context = try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: fixture.day.adding(days: 90), reportingCurrency: .usd,
            rates: [rate])
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(100)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let mwr = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: Money("-100", currency: .eur)),
                InvestorCashFlow(date: fixture.day.adding(days: 90), amount: Money("110", currency: .eur)),
            ], policy: policy)
        #expect(mwr.value != nil)
        #expect(mwr.gaps.isEmpty)
    }

    @Test func policyViolationsNameTheirOwnError() throws {
        let tolerance = try NumericalTolerance(absolute: 1e-8, relative: 0)
        let valid = try NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(1))
        let atMinusOne = try NumericalInterval(lower: AnalyticScalar(-1), upper: AnalyticScalar(1))
        #expect(throws: AnalyticError.invalidInterval) {
            try MoneyWeightedPolicy(bracket: atMinusOne, tolerance: tolerance, normalizedEvaluationError: 1e-12)
        }
        for iterations in [0, 4097] {
            #expect(throws: AnalyticError.invalidIterationLimit) {
                try MoneyWeightedPolicy(
                    bracket: valid, tolerance: tolerance, maximumIterations: iterations,
                    normalizedEvaluationError: 1e-12)
            }
        }
        for error in [0, Double.nan] {
            #expect(throws: AnalyticError.invalidErrorBound) {
                try MoneyWeightedPolicy(bracket: valid, tolerance: tolerance, normalizedEvaluationError: error)
            }
        }
    }

    typealias UniqueRoot = (root: RootEstimate, outcome: MoneyWeightedOutcome)
    func uniqueRoot(_ flows: [(day: Int, amount: String)]) throws -> UniqueRoot {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 400)
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: flows.map {
                try InvestorCashFlow(date: fixture.day.adding(days: $0.day), amount: fixture.money($0.amount))
            }, policy: policy)
        let outcome = try #require(result.value?.outcome)
        guard case .conditionallyUnique(let root) = outcome else { throw DomainValidationError.invalidValue("outcome") }
        return (root, outcome)
    }

    @Test(arguments: [
        [(0, "-100"), (180, "-50"), (365, "160")],
        [(0, "100"), (180, "-50"), (365, "-60")],
    ])
    func oneSignChangeAfterSeveralContributionsIsConditionallyUnique(flows: [(Int, String)]) throws {
        let found = try uniqueRoot(flows.map { (day: $0.0, amount: $0.1) })
        // Independent check: the found rate zeroes the net present value of the stated flows.
        let rate = found.root.value.rawValue
        let npv = flows.reduce(0.0) { $0 + (Double($1.1) ?? 0) / pow(1 + rate, Double($1.0) / 365) }
        #expect(abs(npv) < 1e-6)
        #expect(rate > 0 && rate < 0.3)
    }

    @Test func sameDayFlowsThatNetToOneSignChangeAreAccepted() throws {
        // Raw order -100, +150, -30 changes sign twice; the date-ordered net flows -100, +120 change it once.
        let found = try uniqueRoot([(0, "-100"), (365, "150"), (365, "-30")])
        #expect(abs(found.root.value.rawValue - 0.2) <= 1e-7)
    }

    /// The residual helper cannot throw on its own through this boundary: the solver has already evaluated
    /// the same tolerance at the same point. This test pins the fail-closed outcome of the nearest reachable
    /// case, an overflowing relative budget with a derivative bound, as a result and not as a thrown error.
    @Test func anOverflowingRelativeBudgetWithADerivativeBoundFailsClosed() throws {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 400)
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(4000)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 1e308), normalizedEvaluationError: 1e-12,
            derivativeMagnitudeLowerBound: AnalyticScalar(1e-9))
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: fixture.money("-1")),
                InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("1001")),
            ], policy: policy)
        guard case .numericalFailure(.toleranceOverflow) = result.value?.outcome else {
            Issue.record("An overflowing tolerance must remain a numerical failure")
            return
        }
    }

    @Test func aFlowThatQuantizesAwayWithItsOnlyOppositeSignIsAnUnderflow() throws {
        let fixture = try AnalyticsFixture()
        let context = try fixture.context(cutoffDay: 400)
        let policy = try MoneyWeightedPolicy(
            bracket: NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(0.3)),
            tolerance: NumericalTolerance(absolute: 1e-8, relative: 0), normalizedEvaluationError: 1e-12)
        let result = try PortfolioReturnEngine.moneyWeighted(
            context: context, current: context.basis,
            flows: [
                InvestorCashFlow(date: fixture.day, amount: fixture.money("-10000000000000000")),
                InvestorCashFlow(date: fixture.day.adding(days: 365), amount: fixture.money("1")),
            ], policy: policy)
        #expect(result.value?.outcome == .numericalFailure(.coefficientUnderflow))
    }

    @Test func aDroppedTinyFlowStillSolvesWhileBothSignsRemain() throws {
        // The +1 flow is 1e-16 of the largest flow and quantizes to zero; it is inside the asserted error.
        let found = try uniqueRoot([(0, "-10000000000000000"), (180, "1"), (365, "11000000000000000")])
        #expect(abs(found.root.value.rawValue - 0.1) <= 1e-7)
    }
}
