import Foundation

enum FundingArithmetic {
    static func validateRates(_ rates: [ExchangeRateBasis]) throws {
        try PlanningValidation.unique(rates.map(\.id))
        try PlanningValidation.unique(rates.map(\.pair))
        let currencies = rates.flatMap { [$0.pair.source, $0.pair.destination] }
        try validateCurrencies(currencies)
    }

    static func validateCurrencies(_ currencies: [Currency]) throws {
        var precisions: [String: Int] = [:]
        for currency in currencies {
            if let precision = precisions[currency.code], precision != currency.minorUnits {
                throw DomainValidationError.currencyMismatch
            }
            precisions[currency.code] = currency.minorUnits
        }
    }

    static func converted(
        _ money: Money, to currency: Currency, rates: [ExchangeRateBasis], asOf cutoff: FinancialDate
    ) throws -> ExactRational? {
        if money.currency == currency { return ExactRational(money.amount) }
        guard
            let selected = try ExchangeSelection.select(
                pair: CurrencyPair(source: money.currency, destination: currency), asOf: cutoff, rates: rates)
        else { return nil }
        return try ExactRational(money.amount).multiplied(by: selected.multiplier)
    }

    static func money(
        _ amount: ExactRational, currency: Currency, rounding: DecimalRounding = .halfEven
    ) throws -> Money {
        try MoneyCalculations.quantize(
            ExactQuantity(value: amount, unit: .money(currency)),
            using: DecimalQuantization(scale: currency.minorUnits, rounding: rounding)
        ).money
    }

    static func positive(_ value: ExactRational) -> ExactRational { value.isNegative ? .zero : value }

    static func minimum(_ left: ExactRational, _ right: ExactRational) throws -> ExactRational {
        try left.compared(to: right) == .orderedDescending ? right : left
    }
}
