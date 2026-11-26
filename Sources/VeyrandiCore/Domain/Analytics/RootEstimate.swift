public enum RootConvergence: Hashable, Sendable {
    case exactEvaluation
    case bracketTolerance
}

public enum RootAssumption: Hashable, Sendable {
    case continuousFunctionOnInitialBracket
    case suppliedErrorsBoundTrueValues
    case zeroErrorIsACallerAssertion
}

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
    public let cause: RootEvaluationCause?
}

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
