public import Foundation

/// Exact finite decimal. Arithmetic fails when the representation cannot retain the result.
public struct ExactDecimal: Hashable, Comparable, Sendable {
    let value: Decimal

    public init(_ string: String) throws {
        let normalized = try DecimalText.normalize(string)
        try Self.requireSupportedShape(normalized)
        guard let decimal = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
            !decimal.isNaN
        else { throw DomainValidationError.outOfRange("decimal") }
        guard DecimalText.string(decimal) == normalized else { throw DomainValidationError.precisionLoss }
        value = decimal
    }

    /// A decimal has at most 38 significant digits and a power-of-ten exponent from -128 through 127.
    private static func requireSupportedShape(_ normalized: String) throws {
        let unsigned = normalized.hasPrefix("-") ? normalized.dropFirst() : Substring(normalized)
        let parts = unsigned.split(separator: ".", omittingEmptySubsequences: false)
        let fraction = parts.count == 2 ? parts[1] : ""
        var digits = Substring(parts[0] == "0" ? fraction.drop(while: { $0 == "0" }) : parts[0] + fraction)
        var exponent = -fraction.count
        if fraction.isEmpty {
            let trailing = digits.reversed().prefix(while: { $0 == "0" }).count
            if digits.count > trailing {
                digits = digits.dropLast(trailing)
                exponent = trailing
            }
        }
        guard (-128...127).contains(exponent) else { throw DomainValidationError.outOfRange("decimal") }
        guard digits.count <= 38 else { throw DomainValidationError.precisionLoss }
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

    /// Foundation `Decimal` hashes through `Double`, which merges values that differ past 17 digits.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(canonicalString)
    }

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.value < rhs.value }
}
