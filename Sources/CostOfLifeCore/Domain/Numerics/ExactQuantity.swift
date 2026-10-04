public struct ExactQuantity: Hashable, Sendable {
    public let value: ExactRational
    public let unit: NumericUnit
    public init(value: ExactRational, unit: NumericUnit) {
        self.value = value
        self.unit = unit
    }

    public func adding(_ other: Self) throws -> Self {
        try unit.requireMatching(other.unit)
        return Self(value: try value.adding(other.value), unit: unit)
    }

    public func subtracting(_ other: Self) throws -> Self {
        try unit.requireMatching(other.unit)
        return Self(value: try value.subtracting(other.value), unit: unit)
    }

    public func scaled(by scalar: ExactRational) throws -> Self {
        Self(value: try value.multiplied(by: scalar), unit: unit)
    }

    public func ratio(to other: Self) throws -> ExactRatio {
        try ExactRatio(value: value.divided(by: other.value), numeratorUnit: unit, denominatorUnit: other.unit)
    }
}

public struct ExactRatio: Hashable, Sendable {
    public let value: ExactRational
    public let numeratorUnit: NumericUnit
    public let denominatorUnit: NumericUnit
    public init(value: ExactRational, numeratorUnit: NumericUnit, denominatorUnit: NumericUnit) {
        self.value = value
        self.numeratorUnit = numeratorUnit
        self.denominatorUnit = denominatorUnit
    }

    public func applying(to quantity: ExactQuantity) throws -> ExactQuantity {
        try denominatorUnit.requireMatching(quantity.unit)
        return ExactQuantity(value: try value.multiplied(by: quantity.value), unit: numeratorUnit)
    }
}
