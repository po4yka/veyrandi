public import Foundation
public import VeyrandiCore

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

    public static func value(_ text: String, locale: Locale) -> ExactDecimal? {
        do { return try parse(text, locale: locale) } catch { return nil }
    }
}
