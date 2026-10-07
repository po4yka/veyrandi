import Testing
import VeyrandiCore

struct BracketedRootSolverTests {
    @Test func rootsRetainConditionalNumericalEvidence() throws {
        let result = try solve(1, 2) { value in
            try NumericalEstimate(value: AnalyticScalar(value.rawValue * value.rawValue - 2), absoluteError: 0)
        }
        #expect(abs(result.value.rawValue - 1.4142135623730951) < 1e-12)
        #expect(result.finalBracket.lower.rawValue <= 1.4142135623730951)
        #expect(result.finalBracket.upper.rawValue >= 1.4142135623730951)
        #expect(result.absoluteError <= 1e-12)
        #expect(result.method == "bisection")
        #expect(result.methodVersion == 1)
        #expect(result.evaluations == result.iterations + 2)
        #expect(result.conditionalAssumptions.contains(.continuousFunctionOnInitialBracket))
    }

    @Test func uncertainMidpointCannotClaimAnExactRoot() throws {
        do {
            _ = try solve(-1, 1) { value in
                try NumericalEstimate(value: value, absoluteError: value.rawValue == 0 ? 0.1 : 0)
            }
            Issue.record("A zero with positive evaluation error must not be an exact root")
        } catch AnalyticError.uncertainEvaluation(let evidence) {
            #expect(evidence.finalBracket.lower.rawValue == -1)
            #expect(evidence.finalBracket.upper.rawValue == 1)
            #expect(evidence.iterations == 1)
            #expect(evidence.evaluations == 3)
            #expect(evidence.lastEvaluation?.absoluteError == 0.1)
        }
    }

    @Test func failuresKeepSearchEvidenceWithoutGlobalClaims() throws {
        do {
            _ = try solve(1, 2) { value in
                try NumericalEstimate(value: AnalyticScalar(value.rawValue * value.rawValue + 1), absoluteError: 0)
            }
            Issue.record("No sign bracket must fail")
        } catch AnalyticError.noSignBracket(let evidence) {
            #expect(evidence.evaluations == 2)
            #expect(evidence.iterations == 0)
        }
        do {
            _ = try solve(1, 2, maximumIterations: 1) { value in
                try NumericalEstimate(value: AnalyticScalar(value.rawValue * value.rawValue - 2), absoluteError: 0)
            }
            Issue.record("One iteration cannot satisfy the selected tolerance")
        } catch AnalyticError.nonConverged(let evidence) {
            #expect(evidence.finalBracket.lower.rawValue == 1)
            #expect(evidence.finalBracket.upper.rawValue == 1.5)
            #expect(evidence.iterations == 1)
            #expect(evidence.evaluations == 3)
        }
        do {
            _ = try solve(0, 2) { value in
                try NumericalEstimate(
                    value: AnalyticScalar((value.rawValue - 1) * (value.rawValue - 1)), absoluteError: 0)
            }
            Issue.record("A tangent root needs another bracket policy")
        } catch AnalyticError.noSignBracket(let evidence) {
            #expect(evidence.finalBracket.lower.rawValue == 0)
            #expect(evidence.finalBracket.upper.rawValue == 2)
        }
    }

    @Test func endpointsAndMultipleRootsDoNotClaimUniqueness() throws {
        let endpoint = try solve(0, 2) { try NumericalEstimate(value: $0, absoluteError: 0) }
        #expect(endpoint.value.rawValue == 0)
        #expect(endpoint.absoluteError == 0)
        #expect(endpoint.evaluations == 1)
        #expect(endpoint.iterations == 0)
        let multiple = try solve(0, 4) { value in
            let point = value.rawValue
            return try NumericalEstimate(
                value: AnalyticScalar((point - 1) * (point - 2) * (point - 3)), absoluteError: 0)
        }
        #expect(multiple.value.rawValue == 2)
        #expect(multiple.convergence == .exactEvaluation)
        #expect(multiple.conditionalAssumptions.count == 3)
    }

    @Test func uncertainEndpointAndFiniteEvaluationFailuresAreVisible() throws {
        do {
            _ = try solve(-1, 1) { try NumericalEstimate(value: $0, absoluteError: 2) }
            Issue.record("Nominal endpoint signs cannot override their error bounds")
        } catch AnalyticError.uncertainEvaluation(let evidence) {
            #expect(evidence.evaluations == 2)
            #expect(evidence.iterations == 0)
        }
        do {
            _ = try solve(1, 2) { _ in
                try NumericalEstimate(value: AnalyticScalar(.infinity), absoluteError: 0)
            }
            Issue.record("A nonfinite function must fail")
        } catch AnalyticError.evaluationFailed(let evidence) {
            #expect(evidence.evaluations == 1)
            #expect(evidence.lastPoint?.rawValue == 1)
            #expect(evidence.lastEvaluation == nil)
        }
    }

    @Test func evaluationFailureKeepsTheCauseOfTheThrownError() throws {
        do {
            _ = try solve(1, 2) { _ in throw AnalyticError.nonfiniteValue }
            Issue.record("A throwing evaluator must fail")
        } catch AnalyticError.evaluationFailed(let evidence) {
            #expect(evidence.cause == .nonfiniteValue)
            #expect(evidence.evaluations == 1)
        }
        struct ForeignFailure: Error {}
        do {
            _ = try solve(1, 2) { _ in throw ForeignFailure() }
            Issue.record("A throwing evaluator must fail")
        } catch AnalyticError.evaluationFailed(let evidence) {
            #expect(evidence.cause == .other)
        }
        do {
            _ = try solve(1, 2) { _ in throw AnalyticError.invalidErrorBound }
            Issue.record("A throwing evaluator must fail")
        } catch AnalyticError.evaluationFailed(let evidence) {
            #expect(evidence.cause == .invalidErrorBound)
        }
    }

    @Test func aRelativeOnlyToleranceCannotLocateARootAtZero() throws {
        do {
            _ = try BracketedRootSolver.solve(
                bracket: NumericalInterval(lower: AnalyticScalar(-1), upper: AnalyticScalar(2)),
                tolerance: NumericalTolerance(absolute: 0, relative: 1e-8), maximumIterations: 256
            ) { try NumericalEstimate(value: $0, absoluteError: 0) }
            Issue.record("A relative-only budget must not locate a root at zero")
        } catch AnalyticError.nonConverged(let evidence) {
            #expect(evidence.evaluations > 0)
        }
    }

    @Test func aNarrowVerifiedBracketCanKeepAnUncertainResidual() throws {
        let result = try BracketedRootSolver.solve(
            bracket: NumericalInterval(lower: AnalyticScalar(-1), upper: AnalyticScalar(1)),
            tolerance: NumericalTolerance(absolute: 1.0.nextUp, relative: 0), maximumIterations: 1
        ) { value in
            try NumericalEstimate(value: value, absoluteError: value.rawValue == 0 ? 0.25 : 0)
        }
        #expect(result.convergence == .bracketTolerance)
        #expect(result.finalBracket.lower.rawValue == -1)
        #expect(result.finalBracket.upper.rawValue == 1)
        #expect(result.residual.absoluteError == 0.25)
        #expect(result.absoluteError <= 1.0.nextUp)
    }

    @Test func representationStagnationAndLimitsAreExplicit() throws {
        let lower = try AnalyticScalar(1)
        let upper = try AnalyticScalar(1.0.nextUp)
        let bracket = try NumericalInterval(lower: lower, upper: upper)
        do {
            _ = try BracketedRootSolver.solve(
                bracket: bracket,
                tolerance: NumericalTolerance(absolute: .leastNonzeroMagnitude, relative: 0), maximumIterations: 100
            ) { value in
                try NumericalEstimate(value: AnalyticScalar(value == lower ? -1 : 1), absoluteError: 0)
            }
            Issue.record("An unrepresentable interior point must not consume the full budget")
        } catch AnalyticError.stagnation(let evidence) {
            #expect(evidence.finalBracket == bracket)
            #expect(evidence.evaluations == 2)
            #expect(evidence.iterations == 0)
        }
        for limit in [0, -1, 4097] {
            #expect(throws: AnalyticError.invalidIterationLimit) {
                try BracketedRootSolver.solve(
                    bracket: bracket, tolerance: NumericalTolerance(absolute: 1, relative: 0), maximumIterations: limit
                ) { try NumericalEstimate(value: $0, absoluteError: 0) }
            }
        }
    }

    @Test func overflowingBoundsAndToleranceCannotProduceInfiniteRootEvidence() throws {
        do {
            _ = try solve(-Double.greatestFiniteMagnitude, .greatestFiniteMagnitude) {
                try NumericalEstimate(value: $0, absoluteError: 0)
            }
            Issue.record("An unrepresentable outward radius must fail explicitly")
        } catch AnalyticError.boundsOverflow(let evidence) {
            #expect(evidence.evaluations == 2)
            #expect(evidence.finalBracket.lower.rawValue.isFinite)
            #expect(evidence.finalBracket.upper.rawValue.isFinite)
        }
        let bracket = try NumericalInterval(
            lower: AnalyticScalar(Double.greatestFiniteMagnitude / 2), upper: AnalyticScalar(.greatestFiniteMagnitude)
        )
        do {
            _ = try BracketedRootSolver.solve(
                bracket: bracket, tolerance: NumericalTolerance(absolute: 0, relative: 2), maximumIterations: 10
            ) { value in
                try NumericalEstimate(
                    value: AnalyticScalar(value.rawValue - bracket.midpoint.rawValue), absoluteError: 0)
            }
            Issue.record("Infinite tolerance must not accept a root")
        } catch AnalyticError.toleranceOverflow(let evidence) {
            #expect(evidence.evaluations == 2)
            #expect(evidence.iterations == 0)
        }
    }
    private func solve(
        _ lower: Double,
        _ upper: Double,
        maximumIterations: Int = 100,
        function: (AnalyticScalar) throws -> NumericalEstimate
    ) throws -> RootEstimate {
        try BracketedRootSolver.solve(
            bracket: NumericalInterval(lower: AnalyticScalar(lower), upper: AnalyticScalar(upper)),
            tolerance: NumericalTolerance(absolute: 1e-12, relative: 0),
            maximumIterations: maximumIterations, function: function
        )
    }
}
