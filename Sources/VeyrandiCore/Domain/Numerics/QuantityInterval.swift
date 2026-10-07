public struct QuantityInterval: Hashable, Sendable {
    public let lower: ExactQuantity
    public let upper: ExactQuantity
    public let basis: RationalInterval
    public var unit: NumericUnit { lower.unit }

    public init(lower: ExactQuantity, upper: ExactQuantity) throws {
        try lower.unit.requireMatching(upper.unit)
        basis = try RationalInterval(lower: lower.value, upper: upper.value)
        self.lower = lower
        self.upper = upper
    }

    public func quantizedOutward(scale: Int) throws -> QuantizedQuantityInterval {
        if case .money(let currency) = unit, scale > currency.minorUnits {
            throw DomainValidationError.outOfRange("interval scale")
        }
        return QuantizedQuantityInterval(bounds: try basis.quantizedOutward(scale: scale), basis: self)
    }
}

public struct QuantizedQuantityInterval: Hashable, Sendable {
    public let bounds: QuantizedInterval
    public let basis: QuantityInterval
    public var unit: NumericUnit { basis.unit }
    public var lower: QuantizedDecimal { bounds.lower }
    public var upper: QuantizedDecimal { bounds.upper }

    init(bounds: QuantizedInterval, basis: QuantityInterval) {
        self.bounds = bounds
        self.basis = basis
    }
}
