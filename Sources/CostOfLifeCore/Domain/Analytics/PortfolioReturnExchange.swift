enum PortfolioReturnExchange {
    static func convert(
        _ money: Money, on date: FinancialDate,
        context: FinancialCalculationContext
    ) throws -> ExactQuantity? {
        if money.currency == context.reportingCurrency { return MoneyCalculations.quantity(money) }
        guard date <= context.cutoff,
            let rate = try ExchangeSelection.select(
                pair: CurrencyPair(source: money.currency, destination: context.reportingCurrency),
                asOf: date, rates: context.rates, policy: context.exchangePolicy)
        else { return nil }
        return ExactQuantity(
            value: try ExactRational(money.amount).multiplied(by: rate.multiplier),
            unit: .money(context.reportingCurrency))
    }
}
