public struct NumericalTolerance: Hashable, Sendable {
    public let absolute: Double
    public let relative: Double

    public init(absolute: Double, relative: Double) throws {
        guard absolute.isFinite, relative.isFinite, absolute >= 0, relative >= 0, absolute > 0 || relative > 0 else {
            throw AnalyticError.invalidTolerance
        }
        self.absolute = absolute
        self.relative = relative
    }

    /// Maximum absolute or relative location error, with no infinite threshold.
    public func threshold(at value: AnalyticScalar) throws -> Double {
        let scaled = relative * abs(value.rawValue)
        guard scaled.isFinite else { throw AnalyticError.unrepresentableTolerance }
        return max(absolute, scaled)
    }
}
