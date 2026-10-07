import Foundation

enum PlanningValidation {
    static func unique<ID: Hashable>(_ identifiers: [ID]) throws {
        guard Set(identifiers).count == identifiers.count else {
            throw DomainValidationError.duplicateIdentity
        }
    }

    /// A total order by space and component identifier text, for errors that must not depend on hashing.
    static func identifierOrder(_ lhs: ScopedReference<EventComponent>, _ rhs: ScopedReference<EventComponent>) -> Bool
    {
        (lhs.spaceID.rawValue.uuidString, lhs.id.rawValue.uuidString)
            < (rhs.spaceID.rawValue.uuidString, rhs.id.rawValue.uuidString)
    }

    static func nonnegative(_ money: Money) throws {
        guard !money.amount.isNegative else { throw DomainValidationError.outOfRange("negative amount") }
    }

    static func fraction(_ value: ExactDecimal) throws {
        guard value >= .zero && value <= .one else {
            throw DomainValidationError.outOfRange("fraction")
        }
    }

    static func name(_ value: String) throws {
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("empty name")
        }
    }

    static func conversion(source: Money, target: Money, rate: ExchangeRateBasis?) throws {
        if source.currency == target.currency {
            guard source == target,
                rate.map({
                    $0.rate == .one && $0.pair.source == source.currency && $0.pair.destination == target.currency
                }) ?? true
            else {
                throw DomainValidationError.invalidValue("same-currency coverage")
            }
            return
        }
        guard let rate, rate.pair.source == source.currency, rate.pair.destination == target.currency else {
            throw DomainValidationError.currencyMismatch
        }
        let converted = try source.amount.multiplied(by: rate.rate).rounded(scale: target.currency.minorUnits)
        guard converted == target.amount else { throw DomainValidationError.invalidValue("converted coverage") }
    }

    static func total(_ amounts: [Money], currency: Currency) throws -> Money {
        try amounts.reduce(Money(.zero, currency: currency)) { try $0.adding($1) }
    }
}
