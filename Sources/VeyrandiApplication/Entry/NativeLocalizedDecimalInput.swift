import Foundation
public import VeyrandiCore

/// Exact localized numeric entry with a declared scale, independent of a currency.
public enum NativeLocalizedDecimalInput {
    public static func parse(
        _ text: String, maximumFractionDigits: Int, localeIdentifier: String
    ) throws -> ExactDecimal {
        guard (0...128).contains(maximumFractionDigits) else {
            throw DomainValidationError.outOfRange("input fraction scale")
        }
        let canonical = try canonicalText(
            text, maximumFractionDigits: maximumFractionDigits, locale: Locale(identifier: localeIdentifier))
        return try ExactDecimal(canonical)
    }

    private static func canonicalText(_ text: String, maximumFractionDigits: Int, locale: Locale) throws -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let negative = value.hasPrefix("-") || value.hasPrefix("−")
        if negative { value.removeFirst() }
        let decimal = locale.decimalSeparator ?? "."
        let parts = value.components(separatedBy: decimal)
        guard (1...2).contains(parts.count) else { throw DomainValidationError.invalidValue("amount separators") }
        let integer = try integerText(parts[0], locale: locale)
        if parts.count == 1 { return (negative ? "-" : "") + integer }
        let fraction = parts[1]
        guard asciiDigits(fraction), fraction.count <= maximumFractionDigits else {
            throw DomainValidationError.invalidValue("amount fraction digits")
        }
        return (negative ? "-" : "") + integer + "." + fraction
    }

    private static func integerText(_ text: String, locale: Locale) throws -> String {
        let grouping = locale.groupingSeparator ?? ","
        var value = text
        if [" ", "\u{00A0}", "\u{202F}"].contains(grouping) {
            for space in [" ", "\u{00A0}", "\u{202F}"] { value = value.replacingOccurrences(of: space, with: grouping) }
        }
        let groups = value.components(separatedBy: grouping)
        guard groups.allSatisfy(asciiDigits),
            groups.count == 1 || ((1...3).contains(groups[0].count) && groups.dropFirst().allSatisfy { $0.count == 3 })
        else { throw DomainValidationError.invalidValue("amount grouping") }
        return groups.joined()
    }

    private static func asciiDigits(_ value: String) -> Bool {
        !value.isEmpty && value.utf8.allSatisfy { (48...57).contains($0) }
    }
}
