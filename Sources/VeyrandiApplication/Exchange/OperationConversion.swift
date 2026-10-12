public import VeyrandiCore

/// Conversion for an operation. Rates are destination units per source unit.
public enum OperationConversion {
    public static func manual(
        _ money: Money, to destination: Currency, rate: String, date: FinancialDate
    ) throws -> QuantizedMoney {
        let basis = try ExchangeRateBasis.manual(
            pair: CurrencyPair(source: money.currency, destination: destination), rate: rate, date: date)
        return try preview(money, using: basis)
    }

    public static func preview(_ money: Money, using basis: ExchangeRateBasis) throws -> QuantizedMoney {
        try money.requireEntryPrecision()
        try money.requireNonzero()
        let result = try MoneyCalculations.converted(money, using: basis)
        try result.money.requireNonzero()
        return result
    }
}
