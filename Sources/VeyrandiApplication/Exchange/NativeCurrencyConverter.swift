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
    /// True when every rate of the route is a manual rate of the person.
    public let isManual: Bool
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
        // A rate of the pair, in either direction, beats a cross rate; the newer of the two directions wins.
        if let pair = leg(source, target, rates) {
            return pair.inverse ? .inverse(pair.rate) : .direct(pair.rate)
        }
        // A cross rate goes through the currency whose older leg is the newest; a tie goes to the first code.
        let currencies = Set(rates.flatMap { [$0.pair.source.code, $0.pair.destination.code] })
        var best: (route: NativeConversionRoute, date: FinancialDate)?
        for code in currencies.sorted() where code != source.code && code != target.code {
            guard let via = try? Currency(code: code), let first = leg(source, via, rates),
                let second = leg(via, target, rates)
            else { continue }
            let date = min(first.rate.provenance.date, second.rate.provenance.date)
            guard best.map({ date > $0.date }) ?? true else { continue }
            best = (
                .cross(
                    via: via, first: first.rate, second: second.rate, firstInverse: first.inverse,
                    secondInverse: second.inverse), date
            )
        }
        return best?.route
    }

    /// The newer of the two directions of a pair; on the same day the direct rate wins.
    private static func leg(
        _ source: Currency, _ target: Currency, _ rates: [ExchangeRateBasis]
    ) -> (rate: ExchangeRateBasis, inverse: Bool)? {
        let direct = newest(source, target, rates)
        let inverse = newest(target, source, rates)
        if let direct, let inverse, inverse.provenance.date > direct.provenance.date { return (inverse, true) }
        if let direct { return (direct, false) }
        return inverse.map { ($0, true) }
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
            sources: Array(Set(used.map(\.provenance.source))).sorted(),
            isManual: !used.isEmpty && used.allSatisfy(\.provenance.manualOverride))
    }
}
