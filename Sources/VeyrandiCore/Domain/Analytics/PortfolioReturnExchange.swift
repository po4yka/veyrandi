enum PortfolioReturnExchange {
    static func convert(
        _ money: Money, on date: FinancialDate,
        context: FinancialCalculationContext
    ) throws -> ExactQuantity? {
        if money.currency == context.reportingCurrency { return MoneyCalculations.quantity(money) }
        guard date <= context.cutoff,
            let rate = try context.selectedRate(
                pair: CurrencyPair(source: money.currency, destination: context.reportingCurrency), asOf: date)
        else { return nil }
        return ExactQuantity(
            value: try ExactRational(money.amount).multiplied(by: rate.multiplier),
            unit: .money(context.reportingCurrency))
    }
}
