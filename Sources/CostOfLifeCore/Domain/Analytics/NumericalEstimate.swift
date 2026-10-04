/// Ordered finite bounds, not a statistical confidence interval.
public struct NumericalInterval: Hashable, Sendable {
    public let lower: AnalyticScalar
    public let upper: AnalyticScalar

    public init(lower: AnalyticScalar, upper: AnalyticScalar) throws {
        guard lower <= upper else { throw AnalyticError.invalidInterval }
        self.lower = lower
        self.upper = upper
    }

    public func contains(_ value: AnalyticScalar) -> Bool {
        lower <= value && value <= upper
    }

    public var midpoint: AnalyticScalar {
        let low = lower.rawValue
        let high = upper.rawValue
        let middle = low.sign == high.sign ? low + (high - low) / 2 : low / 2 + high / 2
        return AnalyticScalar(validated: middle)
    }

    /// A conservative radius about the representable midpoint.
    public func errorRadius() throws -> Double {
        let distance = max(midpoint.rawValue - lower.rawValue, upper.rawValue - midpoint.rawValue)
        let radius = distance == 0 ? 0 : distance.nextUp
        guard radius.isFinite else { throw AnalyticError.unrepresentableBounds }
        return radius
    }
}

/// The caller asserts that the true evaluation is within these bounds.
public struct NumericalEstimate: Hashable, Sendable {
    public let value: AnalyticScalar
    public let absoluteError: Double
    public let bounds: NumericalInterval

    public init(value: AnalyticScalar, absoluteError: Double) throws {
        guard absoluteError.isFinite, absoluteError >= 0 else { throw AnalyticError.invalidErrorBound }
        let lower = absoluteError == 0 ? value.rawValue : (value.rawValue - absoluteError).nextDown
        let upper = absoluteError == 0 ? value.rawValue : (value.rawValue + absoluteError).nextUp
        guard lower.isFinite, upper.isFinite else { throw AnalyticError.unrepresentableBounds }
        self.value = value
        self.absoluteError = absoluteError
        bounds = try NumericalInterval(lower: AnalyticScalar(lower), upper: AnalyticScalar(upper))
    }
}
