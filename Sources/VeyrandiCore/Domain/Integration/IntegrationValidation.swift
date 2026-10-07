import Foundation

internal enum IntegrationValidation {
    static func requireFinite(_ instant: Date, field: String) throws {
        guard instant.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue(field)
        }
    }

    private static let knownTimeZones = Set(TimeZone.knownTimeZoneIdentifiers).union(["UTC"])

    /// Accepts only canonical zone identifiers. `TimeZone(identifier:)` alone also resolves legacy abbreviations
    /// such as EST or IST, which name different offsets in different places. Foundation omits UTC from its
    /// known list, so it is added.
    static func requireTimeZone(_ identifier: String, field: String) throws {
        guard knownTimeZones.contains(identifier), TimeZone(identifier: identifier) != nil else {
            throw DomainValidationError.invalidValue(field)
        }
    }

    /// Returns the trimmed text; it fails when the text is blank, too long, or holds a control or format scalar.
    static func requireNonblank(_ text: String, field: String, maximumLength: Int = 256) throws -> String {
        guard let label = DomainText.label(text, maximumLength: maximumLength) else {
            throw DomainValidationError.invalidValue(field)
        }
        return label
    }
}
