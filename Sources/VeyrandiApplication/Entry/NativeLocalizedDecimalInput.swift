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
        // A right-to-left locale writes direction marks around the sign; they carry no value.
        var value = String(
            text.unicodeScalars.filter { !["\u{200E}", "\u{200F}", "\u{061C}"].contains($0) }
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        let negative = value.hasPrefix("-") || value.hasPrefix("−")
        if negative { value.removeFirst() }
        let decimal = locale.decimalSeparator ?? "."
        let parts = value.components(separatedBy: decimal)
        guard (1...2).contains(parts.count) else { throw DomainValidationError.invalidValue("amount separators") }
        let integer = try integerText(parts[0], locale: locale)
        if parts.count == 1 { return (negative ? "-" : "") + integer }
        guard let fraction = digits(parts[1], locale: locale), fraction.count <= maximumFractionDigits else {
            throw DomainValidationError.invalidValue("amount fraction digits")
        }
        return (negative ? "-" : "") + integer + "." + fraction
    }

    /// The groups follow the locale: three digits in most locales, and three then two in the Indian system.
    private static func integerText(_ text: String, locale: Locale) throws -> String {
        let grouping = locale.groupingSeparator ?? ","
        var value = text
        if [" ", "\u{00A0}", "\u{202F}"].contains(grouping) {
            for space in [" ", "\u{00A0}", "\u{202F}"] { value = value.replacingOccurrences(of: space, with: grouping) }
        }
        let groups = try value.components(separatedBy: grouping).map { group in
            guard let group = digits(group, locale: locale) else {
                throw DomainValidationError.invalidValue("amount grouping")
            }
            return group
        }
        guard groups.count > 1 else { return groups[0] }
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        let last = formatter.groupingSize > 0 ? formatter.groupingSize : 3
        let other = formatter.secondaryGroupingSize > 0 ? formatter.secondaryGroupingSize : last
        guard groups[groups.count - 1].count == last, (1...other).contains(groups[0].count),
            groups.dropFirst().dropLast().allSatisfy({ $0.count == other })
        else { throw DomainValidationError.invalidValue("amount grouping") }
        return groups.joined()
    }

    /// ASCII digits, and the digits that the locale writes (for example Arabic-Indic), as ASCII digits. Nil when the
    /// text is empty or has another character: digits of a script that the locale does not use are not accepted.
    private static func digits(_ value: String, locale: Locale) -> String? {
        guard !value.isEmpty else { return nil }
        let zero = localeZero(locale)
        var result = ""
        for scalar in value.unicodeScalars {
            if (48...57).contains(scalar.value) {
                result.unicodeScalars.append(scalar)
            } else if let zero, (zero...zero + 9).contains(scalar.value),
                let digit = Unicode.Scalar(scalar.value - zero + 48)
            {
                result.unicodeScalars.append(digit)
            } else {
                return nil
            }
        }
        return result
    }

    /// The code point of the digit zero of the locale. Each Unicode decimal digit set is contiguous from its zero.
    private static func localeZero(_ locale: Locale) -> UInt32? {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .none
        guard let scalar = formatter.string(from: 0)?.unicodeScalars.first,
            scalar.properties.generalCategory == .decimalNumber
        else { return nil }
        return scalar.value
    }
}
