public import Foundation
public import VeyrandiCore

/// Strict amount entry. The draft remains owned by the form when parsing fails.
public enum LocalizedMoneyInput {
    public static func parse(_ text: String, currency: Currency, locale: Locale) throws -> Money {
        let canonical = try canonicalText(text, currency: currency, locale: locale)
        let money = try Money(canonical, currency: currency)
        try money.requireEntryPrecision()
        return money
    }

    private static func canonicalText(_ text: String, currency: Currency, locale: Locale) throws -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let negative = value.hasPrefix("-") || value.hasPrefix("−")
        if negative { value.removeFirst() }
        let decimal = locale.decimalSeparator ?? "."
        let parts = value.components(separatedBy: decimal)
        guard (1...2).contains(parts.count) else { throw DomainValidationError.invalidValue("amount separators") }
        let integer = try integerText(parts[0], locale: locale)
        if parts.count == 1 { return (negative ? "-" : "") + integer }
        let fraction = parts[1]
        guard asciiDigits(fraction), fraction.count <= currency.minorUnits else {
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
