import Testing
import VeyrandiCore
import VeyrandiPresentation

struct OverviewChartGeometryTests {
    @Test func oneOutlierCannotFlattenTheOtherDaysOrHideTheAverage() {
        #expect(OverviewChartGeometry.spendingScale([0, 3, 4, 40], average: 11.75) == 11.75)
        #expect(OverviewChartGeometry.spendingScale([0, 3, 4, 8], average: 3.75) == 8)
        #expect(OverviewChartGeometry.spendingScale([-2, 0, 40], average: 12) == 40)
        #expect(OverviewChartGeometry.spendingScale([], average: nil) == 1)
    }

    @Test func fractionalConvertedFlowPreservesBothExpensesAndFitsTheTrack() throws {
        let income = try money("0.02")
        let category = try money("0.005")
        let difference = try money("0.01")
        #expect(OverviewChartGeometry.value(category) == 0.005)
        let flow = try #require(
            OverviewChartGeometry.flow(income: income, expenses: [category, category], difference: difference))
        #expect(flow.incomeShare == 1)
        #expect(flow.shortfallShare == 0)
        #expect(flow.targetShares == [0.25, 0.25, 0.5])
        #expect(200 * flow.incomeShare <= 200)
        #expect(flow.targetShares.allSatisfy { $0 > 0 })
    }

    @Test func signedBarsShareOneZeroLineAndOneScale() {
        let scale = OverviewSignedScale([210, -70, 0])
        #expect(scale.zero(width: 100, minimum: 4) == 25)
        #expect(scale.bar(210, width: 100, minimum: 4) == (25, 75))
        #expect(scale.bar(-70, width: 100, minimum: 4) == (0, 25))
        #expect(scale.bar(0, width: 100, minimum: 4) == (25, 0))
        #expect(OverviewSignedScale([-5, -10]).bar(-10, width: 100, minimum: 4) == (0, 100))
        #expect(OverviewSignedScale([]).bar(0, width: 100, minimum: 4) == (0, 0))
    }

    @Test func aTinySignedBarStaysOnItsSideOfTheZeroLine() {
        let increase = OverviewSignedScale([600, -3])
        #expect(increase.bar(-3, width: 100, minimum: 4) == (0, 4))
        #expect(increase.bar(600, width: 100, minimum: 4) == (4, 96))
        let decrease = OverviewSignedScale([-1000, 1])
        #expect(decrease.bar(1, width: 100, minimum: 4) == (96, 4))
        #expect(decrease.bar(-1000, width: 100, minimum: 4) == (0, 96))
    }

    @Test func exactGeometryPreservesSignedZeroAndNonmoneyValues() throws {
        let zero = try money("0")
        let negative = try money("-0.005")
        #expect(OverviewChartGeometry.value(nil) == nil)
        #expect(OverviewChartGeometry.value(zero) == 0)
        #expect(OverviewChartGeometry.value(negative) == -0.005)
        let count = ExactQuantity(value: try ExactRational(ExactDecimal("1.25")), unit: .scalar)
        #expect(OverviewChartGeometry.value(count) == 1.25)
    }

    @Test func flowKeepsShortfallDistinctAndRejectsMissingOrInconsistentBasis() throws {
        let income = try money("0.02")
        let expense = try money("0.03")
        let difference = try money("-0.01")
        let flow = try #require(
            OverviewChartGeometry.flow(income: income, expenses: [expense], difference: difference))
        #expect(abs(flow.incomeShare - 2.0 / 3.0) < 0.000000000000001)
        #expect(abs(flow.shortfallShare - 1.0 / 3.0) < 0.000000000000001)
        #expect(flow.targetShares == [1])
        #expect(OverviewChartGeometry.flow(income: nil, expenses: [expense], difference: difference) == nil)
        let zero = try money("0")
        #expect(OverviewChartGeometry.flow(income: zero, expenses: [], difference: zero) == nil)
        #expect(OverviewChartGeometry.flow(income: income, expenses: [expense], difference: zero) == nil)
        let scalar = ExactQuantity(value: income.value, unit: .scalar)
        #expect(OverviewChartGeometry.flow(income: scalar, expenses: [expense], difference: difference) == nil)
        let dollars = ExactQuantity(value: expense.value, unit: .money(.usd))
        #expect(OverviewChartGeometry.flow(income: income, expenses: [dollars], difference: difference) == nil)
        let refund = ExactQuantity(value: try expense.value.negated(), unit: expense.unit)
        #expect(OverviewChartGeometry.flow(income: income, expenses: [refund], difference: difference) == nil)
    }

    @Test func aTrueZeroCategoryRetainsItsSourceIndexWithoutPositiveBandWeight() throws {
        let zero = try money("0")
        let income = try money("0.02")
        let half = try money("0.01")
        let flow = try #require(
            OverviewChartGeometry.flow(income: income, expenses: [zero, half], difference: half))
        #expect(flow.incomeShare == 1)
        #expect(flow.targetShares == [0, 0.5, 0.5])
    }

    @Test func largeCoprimeComponentsHaveFiniteGeometryWithoutInfinityDivision() throws {
        let value = try ExactRational(
            canonicalNumerator: "1" + String(repeating: "0", count: 4095),
            canonicalDenominator: String(repeating: "9", count: 4096))
        let quantity = ExactQuantity(value: value, unit: .money(.eur))
        let result = try #require(OverviewChartGeometry.value(quantity))
        #expect(result.isFinite)
        #expect(abs(result - 0.1) < 0.000000000000001)
    }

    @Test func unrepresentableGeometryDoesNotBecomeAClaimedZeroOrInfinity() throws {
        for value in [
            try ExactRational(canonicalNumerator: "1" + String(repeating: "0", count: 400), canonicalDenominator: "1"),
            try ExactRational(canonicalNumerator: "1", canonicalDenominator: "1" + String(repeating: "0", count: 400)),
        ] {
            #expect(OverviewChartGeometry.value(.init(value: value, unit: .money(.eur))) == nil)
        }
    }

    @Test func flowNormalizesExactValuesBeforeTheBinaryRangeBoundary() throws {
        let huge = try ExactRational(
            canonicalNumerator: "1" + String(repeating: "0", count: 400), canonicalDenominator: "1")
        let quarter = try huge.divided(by: ExactRational(ExactDecimal("4")))
        let half = try huge.divided(by: ExactRational(ExactDecimal("2")))
        let flow = try #require(
            OverviewChartGeometry.flow(
                income: .init(value: huge, unit: .money(.eur)),
                expenses: [.init(value: quarter, unit: .money(.eur)), .init(value: quarter, unit: .money(.eur))],
                difference: .init(value: half, unit: .money(.eur))))
        #expect(flow.incomeShare == 1)
        #expect(flow.targetShares == [0.25, 0.25, 0.5])
    }

    private func money(_ text: String) throws -> ExactQuantity {
        .init(value: ExactRational(try ExactDecimal(text)), unit: .money(.eur))
    }
}
