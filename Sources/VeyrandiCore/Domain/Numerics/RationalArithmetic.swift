extension ExactRational {
    public func adding(_ other: Self) throws -> Self {
        // Every zero is 0/1, so the general path finds a common divisor of 1 and returns the other operand unchanged.
        if other.isZero { return self }
        if isZero { return other }
        let left = representation
        let right = other.representation
        let common = try UnsignedMagnitude.greatestCommonDivisor(left.denominator, right.denominator)
        let leftFactor = try right.denominator.dividedExactly(by: common)
        let rightFactor = try left.denominator.dividedExactly(by: common)
        let first = try left.numerator.multiplied(
            by: SignedMagnitude(magnitude: leftFactor, isNegative: false))
        let second = try right.numerator.multiplied(
            by: SignedMagnitude(magnitude: rightFactor, isNegative: false))
        let sum = try first.adding(second)
        if sum.magnitude.isZero { return .zero }
        let cancelled = try UnsignedMagnitude.greatestCommonDivisor(sum.magnitude, common)
        return try Self(
            representation: RationalRepresentation(
                numerator: SignedMagnitude(
                    magnitude: sum.magnitude.dividedExactly(by: cancelled), isNegative: sum.isNegative),
                denominator: rightFactor.multiplied(by: right.denominator.dividedExactly(by: cancelled)))
        )
    }

    public func subtracting(_ other: Self) throws -> Self { try adding(other.negated()) }
    public func negated() throws -> Self {
        Self(
            representation: RationalRepresentation(
                numerator: representation.numerator.negated(), denominator: representation.denominator))
    }

    public func multiplied(by other: Self) throws -> Self {
        if isZero || other.isZero { return .zero }
        let left = representation
        let right = other.representation
        let first = try UnsignedMagnitude.greatestCommonDivisor(left.numerator.magnitude, right.denominator)
        let second = try UnsignedMagnitude.greatestCommonDivisor(right.numerator.magnitude, left.denominator)
        let numerator = try left.numerator.magnitude.dividedExactly(by: first)
            .multiplied(by: right.numerator.magnitude.dividedExactly(by: second))
        let denominator = try left.denominator.dividedExactly(by: second)
            .multiplied(by: right.denominator.dividedExactly(by: first))
        return Self(
            representation: RationalRepresentation(
                numerator: SignedMagnitude(magnitude: numerator, isNegative: isNegative != other.isNegative),
                denominator: denominator
            ))
    }

    public func divided(by other: Self) throws -> Self {
        guard !other.isZero else { throw DomainValidationError.invalidValue("division by zero") }
        let inverse = RationalRepresentation(
            numerator: SignedMagnitude(magnitude: other.representation.denominator, isNegative: other.isNegative),
            denominator: other.representation.numerator.magnitude
        )
        return try multiplied(by: Self(representation: inverse))
    }
}
