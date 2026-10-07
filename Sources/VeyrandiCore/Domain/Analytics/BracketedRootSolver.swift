public enum BracketedRootSolver {
    /// Bisection requires caller-asserted continuity and valid evaluation errors.
    public static func solve(
        bracket: NumericalInterval,
        tolerance: NumericalTolerance,
        maximumIterations: Int,
        function: (AnalyticScalar) throws -> NumericalEstimate
    ) throws -> RootEstimate {
        guard (1...4096).contains(maximumIterations) else { throw AnalyticError.invalidIterationLimit }
        var search = BisectionSearch(bracket: bracket, tolerance: tolerance)
        let lowerEvaluation = try search.evaluate(bracket.lower, function: function)
        if lowerEvaluation.isExactZero {
            return try search.exactRoot(at: bracket.lower, residual: lowerEvaluation)
        }
        let upperEvaluation = try search.evaluate(bracket.upper, function: function)
        if upperEvaluation.isExactZero {
            return try search.exactRoot(at: bracket.upper, residual: upperEvaluation)
        }
        guard let lowerSign = lowerEvaluation.sign, let upperSign = upperEvaluation.sign else {
            throw AnalyticError.uncertainEvaluation(search.evidence)
        }
        guard lowerSign != upperSign else {
            throw AnalyticError.noSignBracket(search.evidence)
        }
        return try search.solveInterior(
            lowerSign: lowerSign, maximumIterations: maximumIterations, function: function
        )
    }
}

private struct BisectionSearch {
    var bracket: NumericalInterval
    let tolerance: NumericalTolerance
    var iterations = 0
    var evaluations = 0
    var lastPoint: AnalyticScalar?
    var lastEvaluation: NumericalEstimate?

    var evidence: RootFailureEvidence { evidence(cause: nil) }

    func evidence(cause: RootEvaluationCause?) -> RootFailureEvidence {
        RootFailureEvidence(
            finalBracket: bracket, iterations: iterations, evaluations: evaluations,
            lastPoint: lastPoint, lastEvaluation: lastEvaluation, cause: cause
        )
    }

    mutating func solveInterior(
        lowerSign: FloatingPointSign,
        maximumIterations: Int,
        function: (AnalyticScalar) throws -> NumericalEstimate
    ) throws -> RootEstimate {
        for _ in 0..<maximumIterations {
            let middle = self.bracket.midpoint
            let narrow = try self.meetsTolerance()
            guard narrow || (middle != self.bracket.lower && middle != self.bracket.upper) else {
                throw AnalyticError.stagnation(self.evidence)
            }
            self.iterations += 1
            let evaluation = try self.evaluate(middle, function: function)
            if evaluation.isExactZero { return try self.exactRoot(at: middle, residual: evaluation) }
            if narrow { return try self.result(at: middle, residual: evaluation, convergence: .bracketTolerance) }
            guard let sign = evaluation.sign else { throw AnalyticError.uncertainEvaluation(self.evidence) }
            if sign == lowerSign {
                self.bracket = try NumericalInterval(lower: middle, upper: self.bracket.upper)
            } else {
                self.bracket = try NumericalInterval(lower: self.bracket.lower, upper: middle)
            }
        }
        throw AnalyticError.nonConverged(self.evidence)
    }

    mutating func evaluate(
        _ point: AnalyticScalar,
        function: (AnalyticScalar) throws -> NumericalEstimate
    ) throws -> NumericalEstimate {
        evaluations += 1
        lastPoint = point
        lastEvaluation = nil
        do {
            let evaluation = try function(point)
            lastEvaluation = evaluation
            return evaluation
        } catch {
            throw AnalyticError.evaluationFailed(evidence(cause: Self.cause(of: error)))
        }
    }

    private static func cause(of error: any Error) -> RootEvaluationCause {
        switch error as? AnalyticError {
        case .nonfiniteValue: .nonfiniteValue
        case .unrepresentableBounds: .unrepresentableBounds
        case .invalidErrorBound: .invalidErrorBound
        default: .other
        }
    }

    func meetsTolerance() throws -> Bool {
        do {
            return try radius() <= tolerance.threshold(at: bracket.midpoint)
        } catch AnalyticError.unrepresentableTolerance {
            throw AnalyticError.toleranceOverflow(evidence)
        }
    }

    func radius() throws -> Double {
        do { return try bracket.errorRadius() } catch { throw AnalyticError.boundsOverflow(evidence) }
    }

    mutating func exactRoot(at point: AnalyticScalar, residual: NumericalEstimate) throws -> RootEstimate {
        bracket = try NumericalInterval(lower: point, upper: point)
        return try result(at: point, residual: residual, convergence: .exactEvaluation)
    }

    func result(
        at point: AnalyticScalar,
        residual: NumericalEstimate,
        convergence: RootConvergence
    ) throws -> RootEstimate {
        RootEstimate(
            value: point, finalBracket: bracket, absoluteError: try radius(),
            residual: residual,
            iterations: iterations, evaluations: evaluations, convergence: convergence,
            method: "bisection", methodVersion: 1,
            conditionalAssumptions: [
                .continuousFunctionOnInitialBracket,
                .suppliedErrorsBoundTrueValues,
                .zeroErrorIsACallerAssertion,
            ]
        )
    }
}

private extension NumericalEstimate {
    var isExactZero: Bool { absoluteError == 0 && value.rawValue == 0 }

    var sign: FloatingPointSign? {
        if bounds.lower.rawValue > 0 { return .plus }
        if bounds.upper.rawValue < 0 { return .minus }
        return nil
    }
}
