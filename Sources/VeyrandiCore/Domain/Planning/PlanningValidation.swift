import Foundation

enum PlanningValidation {
    static func unique<ID: Hashable>(_ identifiers: [ID]) throws {
        guard Set(identifiers).count == identifiers.count else {
            throw DomainValidationError.duplicateIdentity
        }
    }

    /// A total order by space and component identifier text, for errors that must not depend on hashing.
    static func identifierOrder(
        _ lhs: ScopedReference<EventComponent>, _ rhs: ScopedReference<EventComponent>
    ) -> Bool {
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
            // An exchange rate cannot exist for one currency, so any rate here is a caller error.
            guard source == target, rate == nil else {
                throw DomainValidationError.invalidValue("same-currency coverage")
            }
            return
        }
        guard let rate, rate.pair.source == source.currency, rate.pair.destination == target.currency else {
            throw DomainValidationError.currencyMismatch
        }
        guard try MoneyCalculations.converted(source, using: rate).money == target else {
            throw DomainValidationError.invalidValue("converted coverage")
        }
    }

    static func total(_ amounts: [Money], currency: Currency) throws -> Money {
        try amounts.reduce(Money(.zero, currency: currency)) { try $0.adding($1) }
    }
}
