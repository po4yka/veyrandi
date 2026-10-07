public enum AnalyticError: Error, Hashable, Sendable {
    case nonfiniteValue
    case invalidErrorBound
    case invalidInterval
    case invalidTolerance
    case unrepresentableBounds
    case unrepresentableTolerance
    case invalidIterationLimit
    case invalidDerivativeBound
    case coefficientUnderflow
    case noSignBracket(RootFailureEvidence)
    case uncertainEvaluation(RootFailureEvidence)
    case nonConverged(RootFailureEvidence)
    case stagnation(RootFailureEvidence)
    case evaluationFailed(RootFailureEvidence)
    case toleranceOverflow(RootFailureEvidence)
    case boundsOverflow(RootFailureEvidence)
}

/// A finite binary estimate. It has no implicit conversion to accepted money.
public struct AnalyticScalar: Hashable, Sendable, Comparable {
    public let rawValue: Double

    public init(_ value: Double) throws {
        guard value.isFinite else { throw AnalyticError.nonfiniteValue }
        rawValue = value == 0 ? 0 : value
    }

    init(validated value: Double) {
        rawValue = value == 0 ? 0 : value
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
