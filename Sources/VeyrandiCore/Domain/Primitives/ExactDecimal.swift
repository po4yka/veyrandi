import Foundation

/// Exact finite decimal. Arithmetic fails when the representation cannot retain the result.
public struct ExactDecimal: Hashable, Comparable, Sendable {
    let value: Decimal

    public init(_ string: String) throws {
        let normalized = try DecimalText.normalize(string)
        guard let decimal = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
            !decimal.isNaN
        else { throw DomainValidationError.outOfRange("decimal") }
        guard DecimalText.string(decimal) == normalized else { throw DomainValidationError.precisionLoss }
        value = decimal
    }

    public init(integer: Int64) { value = Decimal(integer) }

    init(value: Decimal) { self.value = value }

    public static let zero = Self(integer: 0)
    public static let one = Self(integer: 1)

    public var canonicalString: String {
        DecimalText.string(value)
    }

    /// The exact value, for locale formatting at the presentation boundary.
    public var decimalValue: Decimal { value }

    public var isZero: Bool { self == .zero }
    public var isPositive: Bool { self > .zero }
    public var isNegative: Bool { self < .zero }

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.value < rhs.value }
}
