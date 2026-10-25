enum PlanningEngineCapture {
    static func merge(
        _ context: FinancialCalculationContext, _ other: FinancialCalculationContext
    ) throws -> FinancialCalculationContext {
        guard context.basis == other.basis, context.cutoff == other.cutoff,
            context.reportingCurrency == other.reportingCurrency, context.rates == other.rates,
            context.exchangePolicy == other.exchangePolicy
        else {
            throw DomainValidationError.conflict
        }
        return try context.capturing(other.inputs)
    }
}
