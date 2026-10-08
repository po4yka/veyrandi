public enum RootConvergence: Hashable, Sendable {
    case exactEvaluation
    case bracketTolerance
}

public enum RootAssumption: Hashable, Sendable {
    case continuousFunctionOnInitialBracket
    case suppliedErrorsBoundTrueValues
    case zeroErrorIsACallerAssertion
}

/// Why a caller's evaluator failed, kept as a closed value so evidence stays bounded.
public enum RootEvaluationCause: Hashable, Sendable {
    case nonfiniteValue
    case unrepresentableBounds
    case invalidErrorBound
    case other
}

public struct RootFailureEvidence: Hashable, Sendable {
    public let finalBracket: NumericalInterval
    public let iterations: Int
    public let evaluations: Int
    public let lastPoint: AnalyticScalar?
    public let lastEvaluation: NumericalEstimate?
    /// Set only when the failure is `evaluationFailed`.
    public let cause: RootEvaluationCause?
}

/// Conditional root evidence. A found root does not establish uniqueness.
public struct RootEstimate: Hashable, Sendable {
    public let value: AnalyticScalar
    public let finalBracket: NumericalInterval
    public let absoluteError: Double
    public let residual: NumericalEstimate
    public let iterations: Int
    public let evaluations: Int
    public let convergence: RootConvergence
    public let method: String
    public let methodVersion: Int
    public let conditionalAssumptions: [RootAssumption]
}
