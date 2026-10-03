import Foundation

internal enum IntegrationValidation {
    static func requireFinite(_ instant: Date, field: String) throws {
        guard instant.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue(field)
        }
    }
}
