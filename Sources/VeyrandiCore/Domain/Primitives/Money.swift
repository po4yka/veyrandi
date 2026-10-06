public struct Money: Hashable, Sendable {
    public let amount: ExactDecimal
    public let currency: Currency

    public init(_ amount: ExactDecimal, currency: Currency) {
        self.amount = amount
        self.currency = currency
    }

    public init(_ string: String, currency: Currency) throws {
        self.init(try ExactDecimal(string), currency: currency)
    }

    public var isZero: Bool { amount.isZero }
    public var isPositive: Bool { amount.isPositive }
    public var isNegative: Bool { amount.isNegative }

    public func adding(_ other: Self) throws -> Self {
        try require(currency: other.currency)
        return Self(try amount.adding(other.amount), currency: currency)
    }

    public func subtracting(_ other: Self) throws -> Self {
        try require(currency: other.currency)
        return Self(try amount.subtracting(other.amount), currency: currency)
    }

    public func multiplied(by factor: ExactDecimal) throws -> Self {
        Self(try amount.multiplied(by: factor), currency: currency)
    }

    public func negated() throws -> Self { Self(try amount.negated(), currency: currency) }
    public func rounded() throws -> Self { Self(try amount.rounded(scale: currency.minorUnits), currency: currency) }

    public func require(currency: Currency) throws {
        guard self.currency == currency else { throw DomainValidationError.currencyMismatch }
    }

    public func requireNonzero() throws {
        guard !isZero else { throw DomainValidationError.invalidValue("zero money movement") }
    }

    public func requirePositive() throws {
        guard isPositive else { throw DomainValidationError.invalidValue("positive money required") }
    }

    public func requireEntryPrecision() throws {
        guard try rounded().amount == amount else { throw DomainValidationError.precisionLoss }
    }
}
