import Foundation

internal enum IntegrationValidation {
    static func requireFinite(_ instant: Date, field: String) throws {
        guard instant.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue(field)
        }
    }

    /// Accepts only canonical zone identifiers; see `DomainTimeZone`.
    static func requireTimeZone(_ identifier: String, field: String) throws {
        guard DomainTimeZone.zone(for: identifier) != nil else {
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
