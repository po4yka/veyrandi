import Foundation
public import VeyrandiCore

public enum NativeConversionRoute: Hashable, Sendable {
    case direct(ExchangeRateBasis)
    case inverse(ExchangeRateBasis)
    case cross(
        via: Currency, first: ExchangeRateBasis, second: ExchangeRateBasis, firstInverse: Bool, secondInverse: Bool)
    case entered(ExactDecimal)
}

public struct NativeConversion: Hashable, Sendable {
    public let original: Money
    public let converted: Money
    public let rate: ExactRational
    public let route: NativeConversionRoute
    public let rateDate: FinancialDate?
    public let ageDays: Int?
    public let sources: [String]
    public let isManual: Bool
}

public enum NativeCurrencyConverter {
    public static let freshDays = 4

    public static func convert(
        _ amount: Money, to target: Currency, rates: [ExchangeRateBasis], today: FinancialDate
    ) throws -> NativeConversion? {
        guard amount.currency != target else { return nil }
        let rates = rates.filter { $0.provenance.date <= today }
        if let route = route(from: amount.currency, to: target, rates: rates) {
            return try finish(amount, target: target, route: route, today: today)
        }
        return nil
    }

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
        if let pair = leg(source, target, rates) {
            return pair.inverse ? .inverse(pair.rate) : .direct(pair.rate)
        }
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
