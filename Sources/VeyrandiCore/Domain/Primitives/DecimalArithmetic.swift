import Foundation

extension ExactDecimal {
    public func adding(_ other: Self) throws -> Self {
        if isZero { return other }
        if other.isZero { return self }
        if hasAdditionHeadroom && other.hasAdditionHeadroom { return Self(value: value + other.value) }
        return try DecimalCoefficient(self).adding(DecimalCoefficient(other)).decimal()
    }

    private var hasAdditionHeadroom: Bool {
        value.exponent >= -18 && value.magnitude < Decimal(1_000_000_000_000_000_000 as Int64)
    }

    public func subtracting(_ other: Self) throws -> Self {
        try DecimalCoefficient(self).adding(DecimalCoefficient(other).negated()).decimal()
    }

    public func multiplied(by other: Self) throws -> Self {
        try DecimalCoefficient(self).multiplied(by: DecimalCoefficient(other)).decimal()
    }

    public func divided(by other: Self) throws -> Self {
        guard !other.isZero else { throw DomainValidationError.invalidValue("division by zero") }
        var lhs = value
        var rhs = other.value
        var result = Decimal()
        let status = NSDecimalDivide(&result, &lhs, &rhs, .plain)
        guard status == .noError, !result.isNaN else {
            if status == .lossOfPrecision { throw DomainValidationError.precisionLoss }
            throw DomainValidationError.outOfRange("decimal arithmetic")
        }
        let quotient = try Self(DecimalText.string(result))
        guard try quotient.multiplied(by: other) == self else { throw DomainValidationError.precisionLoss }
        return quotient
    }

    public func negated() -> Self { isZero ? self : Self(value: -value) }

    func fits(scale: Int) -> Bool {
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, scale, .bankers)
        return result == value
    }

    public func rounded(scale: Int) throws -> Self {
        guard (0...127).contains(scale) else { throw DomainValidationError.outOfRange("decimal scale") }
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, scale, .bankers)
        guard !result.isNaN else { throw DomainValidationError.outOfRange("rounded decimal") }
        return Self(value: result)
    }
}
