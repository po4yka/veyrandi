public import Foundation
public import VeyrandiCore

/// Rates are exact positive decimals, with the locale decimal separator and no group separators.
public enum NativeEntryRateInput {
    public static func parse(_ text: String, locale: Locale) throws -> ExactDecimal {
        let separator = locale.decimalSeparator ?? "."
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: separator)
        guard (1...2).contains(parts.count),
            parts.allSatisfy({
                !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) }
            })
        else { throw DomainValidationError.invalidValue("rate input") }
        let value = try ExactDecimal(parts.joined(separator: "."))
        guard value.isPositive else { throw DomainValidationError.invalidValue("rate input") }
        return value
    }
}
