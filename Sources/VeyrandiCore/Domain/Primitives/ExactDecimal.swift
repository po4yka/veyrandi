public import Foundation

public struct ExactDecimal: Hashable, Comparable, Sendable {
    let value: Decimal

    public init(_ string: String) throws {
        self = try Self.parsed(string).get()
    }

    public init?(exactly string: String) {
        guard case .success(let decimal) = Self.parsed(string) else { return nil }
        self = decimal
    }

    private static func parsed(_ string: String) -> Result<Self, DomainValidationError> {
        guard let normalized = DecimalText.normalized(string) else { return .failure(.invalidValue("decimal")) }
        if let failure = unsupportedShape(normalized) { return .failure(failure) }
        guard let decimal = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
            !decimal.isNaN
        else { return .failure(.outOfRange("decimal")) }
        guard DecimalText.string(decimal) == normalized else { return .failure(.precisionLoss) }
        return .success(Self(value: decimal))
    }

    private static func unsupportedShape(_ normalized: String) -> DomainValidationError? {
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
        guard (-128...127).contains(exponent) else { return .outOfRange("decimal") }
        guard digits.count <= 38 else { return .precisionLoss }
        return nil
    }

    public init(integer: Int64) { value = Decimal(integer) }

    init(value: Decimal) { self.value = value }

    public static let zero = Self(integer: 0)
    public static let one = Self(integer: 1)

    public var canonicalString: String {
        DecimalText.string(value)
    }

    public var decimalValue: Decimal { value }
    public var doubleApproximation: Double { Double(canonicalString) ?? .nan }

    public var isZero: Bool { self == .zero }
    public var isPositive: Bool { self > .zero }
    public var isNegative: Bool { self < .zero }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(canonicalString)
    }

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.value < rhs.value }
}

extension Decimal {
    public var doubleApproximation: Double { ExactDecimal(value: self).doubleApproximation }
}
