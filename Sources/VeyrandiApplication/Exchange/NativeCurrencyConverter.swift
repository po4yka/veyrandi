import Foundation
public import VeyrandiCore

/// How a conversion found its rate. A cross goes through one shared currency.
public enum NativeConversionRoute: Hashable, Sendable {
    case direct(ExchangeRateBasis)
    case inverse(ExchangeRateBasis)
    case cross(
        via: Currency, first: ExchangeRateBasis, second: ExchangeRateBasis, firstInverse: Bool, secondInverse: Bool)
    /// A rate that the person typed for this one calculation.
    case entered(ExactDecimal)
}

/// An estimate in another currency. It adds no record and changes no balance (F-008).
public struct NativeConversion: Hashable, Sendable {
    public let original: Money
    public let converted: Money
    /// Units of the target currency for one unit of the original currency.
    public let rate: ExactRational
    public let route: NativeConversionRoute
    /// The oldest rate date that the route uses; nil for an entered rate.
    public let rateDate: FinancialDate?
    /// Whole days from the rate date to today; nil for an entered rate.
    public let ageDays: Int?
    /// Sources of the rates, for the caption.
    public let sources: [String]
}

public enum NativeCurrencyConverter {
    /// A rate older than this is shown as old, but still used.
    public static let freshDays = 4

    /// Converts with the newest rate of the pair, its inverse, or a cross through one currency. Nil means no rate
    /// exists: the caller shows "unavailable", never a rate of one.
    public static func convert(
        _ amount: Money, to target: Currency, rates: [ExchangeRateBasis], today: FinancialDate
    ) throws -> NativeConversion? {
        guard amount.currency != target else { return nil }
        // A rate dated after today is not known yet on this day.
        let rates = rates.filter { $0.provenance.date <= today }
        if let route = route(from: amount.currency, to: target, rates: rates) {
            return try finish(amount, target: target, route: route, today: today)
        }
        return nil
    }

    /// Converts with a rate that the person entered for this calculation.
    public static func convert(
        _ amount: Money, to target: Currency, enteredRate: ExactDecimal
    ) throws -> NativeConversion {
        guard enteredRate.isPositive, amount.currency != target else {
            throw DomainValidationError.invalidValue("entered rate")
        }
        return try finish(amount, target: target, route: .entered(enteredRate), today: nil)
    }

    static func route(
        from source: Currency, to target: Currency, rates: [ExchangeRateBasis]
    ) -> NativeConversionRoute? {
        if let rate = newest(source, target, rates) { return .direct(rate) }
        if let rate = newest(target, source, rates) { return .inverse(rate) }
        let currencies = Set(rates.flatMap { [$0.pair.source.code, $0.pair.destination.code] })
        for code in currencies.sorted() where code != source.code && code != target.code {
            guard let via = try? Currency(code: code) else { continue }
            let first = leg(source, via, rates)
            let second = leg(via, target, rates)
            if let first, let second {
                return .cross(
                    via: via, first: first.rate, second: second.rate, firstInverse: first.inverse,
                    secondInverse: second.inverse)
            }
        }
        return nil
    }

    private static func leg(
        _ source: Currency, _ target: Currency, _ rates: [ExchangeRateBasis]
    ) -> (rate: ExchangeRateBasis, inverse: Bool)? {
        if let rate = newest(source, target, rates) { return (rate, false) }
        if let rate = newest(target, source, rates) { return (rate, true) }
        return nil
    }

    private static func newest(
        _ source: Currency, _ target: Currency, _ rates: [ExchangeRateBasis]
    ) -> ExchangeRateBasis? {
        rates.filter { $0.pair.source == source && $0.pair.destination == target }
            .max { lhs, rhs in
                // Same day: the later observation wins, then the identity, so the input order never decides.
                (lhs.provenance.date, lhs.provenance.observedAt ?? .distantPast, lhs.id.rawValue.uuidString)
                    < (rhs.provenance.date, rhs.provenance.observedAt ?? .distantPast, rhs.id.rawValue.uuidString)
            }
    }

    private static func factor(_ rate: ExchangeRateBasis, inverse: Bool) throws -> ExactRational {
        inverse ? try ExactRational.one.divided(by: ExactRational(rate.rate)) : ExactRational(rate.rate)
    }

    private static func finish(
        _ amount: Money, target: Currency, route: NativeConversionRoute, today: FinancialDate?
    ) throws -> NativeConversion {
        let used: [ExchangeRateBasis]
        let rate: ExactRational
        switch route {
        case .direct(let basis): used = [basis]; rate = try factor(basis, inverse: false)
        case .inverse(let basis): used = [basis]; rate = try factor(basis, inverse: true)
        case .cross(_, let first, let second, let firstInverse, let secondInverse):
            used = [first, second]
            rate = try factor(first, inverse: firstInverse).multiplied(by: factor(second, inverse: secondInverse))
        case .entered(let value): used = []; rate = ExactRational(value)
        }
        let quantity = ExactQuantity(
            value: try ExactRational(amount.amount).multiplied(by: rate), unit: .money(target))
        let converted = try MoneyCalculations.quantize(
            quantity, using: DecimalQuantization(scale: target.minorUnits)
        ).money
        let date = used.map(\.provenance.date).min()
        var age: Int?
        if let date, let today { age = date.days(to: today) }
        return .init(
            original: amount, converted: converted, rate: rate, route: route, rateDate: date, ageDays: age,
            sources: Array(Set(used.map(\.provenance.source))).sorted())
    }
}
