import CostOfLifeCore
import Testing

struct AnalyticValueTests {
    @Test func finiteValuesUseCanonicalZero() throws {
        #expect(try AnalyticScalar(1.25).rawValue == 1.25)
        #expect(throws: AnalyticError.nonfiniteValue) { try AnalyticScalar(.infinity) }
        #expect(throws: AnalyticError.nonfiniteValue) { try AnalyticScalar(.nan) }
        #expect(try AnalyticScalar(-0.0).rawValue.sign == .plus)
    }
    @Test func evaluationBoundsRejectNegativeError() throws {
        let estimate = try NumericalEstimate(value: AnalyticScalar(2), absoluteError: 0.25)
        #expect(estimate.bounds.lower.rawValue <= 1.75)
        #expect(estimate.bounds.upper.rawValue >= 2.25)
        #expect(throws: AnalyticError.invalidErrorBound) {
            try NumericalEstimate(value: AnalyticScalar(2), absoluteError: -0.25)
        }
    }

    @Test func uncertaintyCannotCollapseToAnExactZero() throws {
        let estimate = try NumericalEstimate(value: AnalyticScalar(1), absoluteError: 1e-20)
        #expect(estimate.bounds.lower.rawValue < 1)
        #expect(estimate.bounds.upper.rawValue > 1)
        #expect(throws: AnalyticError.invalidErrorBound) {
            try NumericalEstimate(value: AnalyticScalar(0), absoluteError: .nan)
        }
    }

    @Test func toleranceRequiresAPositiveFiniteBudget() throws {
        #expect(try NumericalTolerance(absolute: 1e-6, relative: 0).threshold(at: AnalyticScalar(2)) == 1e-6)
        #expect(try NumericalTolerance(absolute: 0, relative: 0.01).threshold(at: AnalyticScalar(-2)) == 0.02)
        #expect(throws: AnalyticError.invalidTolerance) { try NumericalTolerance(absolute: 0, relative: 0) }
        #expect(throws: AnalyticError.invalidTolerance) { try NumericalTolerance(absolute: -1, relative: 0) }
        #expect(throws: AnalyticError.unrepresentableTolerance) {
            try NumericalTolerance(absolute: 0, relative: 2).threshold(at: AnalyticScalar(.greatestFiniteMagnitude))
        }
    }

    @Test func rootLocationRadiusRoundsOutward() throws {
        let interval = try NumericalInterval(lower: AnalyticScalar(0.1), upper: AnalyticScalar(0.2))
        let radius = try interval.errorRadius()
        #expect(radius > interval.midpoint.rawValue - 0.1)
        #expect(radius > 0.2 - interval.midpoint.rawValue)
        #expect(try NumericalInterval(lower: AnalyticScalar(2), upper: AnalyticScalar(2)).errorRadius() == 0)
    }

    @Test func intervalAndBoundsHaveExplicitRepresentationLimits() throws {
        #expect(throws: AnalyticError.invalidInterval) {
            try NumericalInterval(lower: AnalyticScalar(2), upper: AnalyticScalar(1))
        }
        #expect(throws: AnalyticError.unrepresentableBounds) {
            try NumericalEstimate(value: AnalyticScalar(.greatestFiniteMagnitude), absoluteError: 1)
        }
        let wide = try NumericalInterval(
            lower: AnalyticScalar(-Double.greatestFiniteMagnitude), upper: AnalyticScalar(.greatestFiniteMagnitude)
        )
        #expect(wide.midpoint.rawValue == 0)
        #expect(throws: AnalyticError.unrepresentableBounds) { try wide.errorRadius() }
        let tiny = try NumericalInterval(lower: AnalyticScalar(0), upper: AnalyticScalar(.leastNonzeroMagnitude))
        #expect(try tiny.errorRadius() == Double.leastNonzeroMagnitude.nextUp)
    }
}
