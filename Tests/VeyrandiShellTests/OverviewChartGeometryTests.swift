import Testing
import VeyrandiCore
@testable import VeyrandiUI

struct OverviewChartGeometryTests {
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

    @Test(arguments: [0.99, 0.996, Double(1).nextDown])
    func incompleteGoalRingKeepsTwoStrokeWidthsOfCenterlineGap(fraction: Double) {
        // EUR996 / EUR1000 is 99.6%; its compact label is floored to 99%.
        let diameter = 88.0, lineWidth = 10.0
        let trim = OverviewChartGeometry.progressRingTrim(
            fraction: fraction, diameter: diameter, lineWidth: lineWidth)
        let centerlineGap = (1 - trim) * Double.pi * diameter
        #expect(trim > 0 && trim < 1)
        #expect(centerlineGap >= 2 * lineWidth - 0.000000000001)
        #expect(centerlineGap - lineWidth >= lineWidth - 0.000000000001)
    }

    @Test func goalRingHidesAnArcShorterThanItsRoundCap() {
        let diameter = 88.0, lineWidth = 10.0, fraction = 0.01
        #expect(fraction * Double.pi * diameter < lineWidth)
        #expect(
            OverviewChartGeometry.progressRingTrim(fraction: fraction, diameter: diameter, lineWidth: lineWidth) == 0)
        #expect(OverviewChartGeometry.progressRingTrim(fraction: 0, diameter: diameter, lineWidth: lineWidth) == 0)
    }

    @Test(arguments: [1.0, 1.2]) func reachedGoalRingCloses(fraction: Double) {
        #expect(OverviewChartGeometry.progressRingTrim(fraction: fraction, diameter: 88, lineWidth: 10) == 1)
    }

    @Test(arguments: [0.0, -88.0, Double.nan, Double.infinity])
    func invalidGoalRingDiameterHasNoProgressArc(diameter: Double) {
        #expect(OverviewChartGeometry.progressRingTrim(fraction: 0.6, diameter: diameter, lineWidth: 10) == 0)
    }

    @Test func ordinaryGoalRingKeepsItsSixtyPercentProportion() {
        #expect(OverviewChartGeometry.progressRingTrim(fraction: 0.6, diameter: 88, lineWidth: 10) == 0.6)
    }

    private func money(_ text: String) throws -> ExactQuantity {
        .init(value: ExactRational(try ExactDecimal(text)), unit: .money(.eur))
    }
}
