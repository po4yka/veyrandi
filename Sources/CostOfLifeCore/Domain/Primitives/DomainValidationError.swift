/// Failures at a pure domain boundary. Values and private payloads are not included.
public enum DomainValidationError: Error, Hashable, Sendable {
    case invalidValue(String)
    case outOfRange(String)
    case precisionLoss
    case currencyMismatch
    case scopeMismatch
    case missingReference(String)
    case duplicateIdentity
    case invalidState(String)
    case conflict
    case expired
}
