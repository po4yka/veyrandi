extension ExactDecimal {
    public func scaledByPowerOfTen(_ exponent: Int) throws -> Self {
        guard (-255...255).contains(exponent) else {
            throw DomainValidationError.outOfRange("decimal exponent shift")
        }
        let input = DecimalCoefficient(self)
        return try DecimalCoefficient(coefficient: input.coefficient, scale: input.scale - exponent).decimal()
    }
}
