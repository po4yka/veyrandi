/// Exact reduced fraction. No operation converts financial values to binary floating point.
public struct ExactRational: Hashable, Sendable {
    let representation: RationalRepresentation

    public init(_ decimal: ExactDecimal) { representation = RationalRepresentation(decimal) }

    public init(numerator: ExactDecimal, denominator: ExactDecimal) throws {
        guard !denominator.isZero else { throw DomainValidationError.invalidValue("zero rational denominator") }
        let left = RationalRepresentation(numerator)
        let right = RationalRepresentation(denominator)
        let magnitude = try left.numerator.magnitude.multiplied(by: right.denominator)
        let divisor = try left.denominator.multiplied(by: right.numerator.magnitude)
        representation = try RationalRepresentation(
            numerator: SignedMagnitude(
                magnitude: magnitude, isNegative: numerator.isNegative != denominator.isNegative),
            denominator: divisor
        ).reduced()
    }

    init(representation: RationalRepresentation) { self.representation = representation }

    public static let zero = Self(.zero)
    public static let one = Self(.one)
    public var canonicalNumerator: String { representation.numerator.decimalString }
    public var canonicalDenominator: String { representation.denominator.decimalString }
    public var isZero: Bool { representation.numerator.magnitude.isZero }
    public var isNegative: Bool { representation.numerator.isNegative }
    public var isPositive: Bool { !isZero && !isNegative }
}

extension ExactRational {
    /// Reconstructs the exact bounded current representation without a decimal or binary conversion.
    public init(canonicalNumerator: String, canonicalDenominator: String) throws {
        let negative = canonicalNumerator.hasPrefix("-")
        let digits = negative ? String(canonicalNumerator.dropFirst()) : canonicalNumerator
        for value in [digits, canonicalDenominator] {
            guard !value.isEmpty, value.count <= UnsignedMagnitude.maximumDigits,
                value.utf8.allSatisfy({ (48...57).contains($0) }),
                value == "0" || !value.hasPrefix("0")
            else { throw DomainValidationError.invalidValue("canonical rational grammar") }
        }
        guard canonicalDenominator != "0", canonicalNumerator != "-0" else {
            throw DomainValidationError.invalidValue("canonical rational grammar")
        }
        let source = RationalRepresentation(
            numerator: SignedMagnitude(magnitude: UnsignedMagnitude(finiteDecimalDigits: digits), isNegative: negative),
            denominator: UnsignedMagnitude(finiteDecimalDigits: canonicalDenominator))
        let reduced = try source.reduced()
        guard reduced.numerator.decimalString == canonicalNumerator,
            reduced.denominator.decimalString == canonicalDenominator
        else { throw DomainValidationError.invalidValue("noncanonical rational") }
        representation = reduced
    }
}
