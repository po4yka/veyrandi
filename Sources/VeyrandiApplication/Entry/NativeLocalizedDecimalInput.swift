import Foundation
public import VeyrandiCore

public enum NativeLocalizedDecimalInput {
    public static func parse(
        _ text: String, maximumFractionDigits: Int, localeIdentifier: String
    ) throws -> ExactDecimal {
        let canonical = try canonical(
            text, maximumFractionDigits: maximumFractionDigits, localeIdentifier: localeIdentifier
        ).get()
        return try ExactDecimal(canonical)
    }

    public static func value(
        _ text: String, maximumFractionDigits: Int, localeIdentifier: String
    ) -> ExactDecimal? {
        guard
            case .success(let canonical) = canonical(
                text, maximumFractionDigits: maximumFractionDigits, localeIdentifier: localeIdentifier)
        else { return nil }
        return ExactDecimal(exactly: canonical)
    }

    private static func canonical(
        _ text: String, maximumFractionDigits: Int, localeIdentifier: String
    ) -> Result<String, DomainValidationError> {
        guard (0...128).contains(maximumFractionDigits) else { return .failure(.outOfRange("input fraction scale")) }
        let locale = Locale(identifier: localeIdentifier)
        var value = String(
            text.unicodeScalars.filter { !["\u{200E}", "\u{200F}", "\u{061C}"].contains($0) }
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        let negative = value.hasPrefix("-") || value.hasPrefix("−")
        if negative { value.removeFirst() }
        let decimal = locale.decimalSeparator ?? "."
        let parts = value.components(separatedBy: decimal)
        guard (1...2).contains(parts.count) else { return .failure(.invalidValue("amount separators")) }
        guard let integer = integerText(parts[0], locale: locale) else {
            return .failure(.invalidValue("amount grouping"))
        }
        if parts.count == 1 { return .success((negative ? "-" : "") + integer) }
        guard let fraction = digits(parts[1], locale: locale), fraction.count <= maximumFractionDigits else {
            return .failure(.invalidValue("amount fraction digits"))
        }
        return .success((negative ? "-" : "") + integer + "." + fraction)
    }

    private static func integerText(_ text: String, locale: Locale) -> String? {
        let grouping = locale.groupingSeparator ?? ","
        var value = text
        if [" ", "\u{00A0}", "\u{202F}"].contains(grouping) {
            for space in [" ", "\u{00A0}", "\u{202F}"] { value = value.replacingOccurrences(of: space, with: grouping) }
        }
        var groups: [String] = []
        for group in value.components(separatedBy: grouping) {
            guard let digits = digits(group, locale: locale) else { return nil }
            groups.append(digits)
        }
        guard groups.count > 1 else { return groups[0] }
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        let last = formatter.groupingSize > 0 ? formatter.groupingSize : 3
        let other = formatter.secondaryGroupingSize > 0 ? formatter.secondaryGroupingSize : last
        guard groups[groups.count - 1].count == last, (1...other).contains(groups[0].count),
            groups.dropFirst().dropLast().allSatisfy({ $0.count == other })
        else { return nil }
        return groups.joined()
    }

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
