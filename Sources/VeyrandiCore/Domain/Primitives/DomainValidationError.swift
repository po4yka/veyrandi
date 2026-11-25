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
