public enum DurationUnit: String, Hashable, Sendable {
    case second, minute, hour, day, month, year
}

public struct CountUnit: Hashable, Sendable {
    public let identifier: String
    public init(identifier: String) throws {
        guard let label = DomainText.label(identifier, maximumLength: 256) else {
            throw DomainValidationError.invalidValue("count unit")
        }
        self.identifier = label
    }
}

public enum AssetUnit: Sendable {}

public enum NumericUnit: Hashable, Sendable {
    case scalar
    case money(Currency)
    case duration(DurationUnit)
    case count(CountUnit)
    case asset(ScopedReference<AssetUnit>)

    func requireMatching(_ other: Self) throws {
        guard self == other else {
            if case .money = self, case .money = other { throw DomainValidationError.currencyMismatch }
            throw DomainValidationError.invalidValue("numeric unit mismatch")
        }
    }
}
