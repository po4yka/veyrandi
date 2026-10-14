public import VeyrandiCore

/// A displayed budget and its financial inputs must belong to one accepted read.
public enum NativeBudgetAnalysis {
    public static func displayAmount(_ quantity: ExactQuantity) throws -> QuantizedMoney {
        guard case .money(let currency) = quantity.unit else {
            throw DomainValidationError.invalidValue("budget display quantity")
        }
        return try MoneyCalculations.quantize(quantity, using: DecimalQuantization(scale: currency.minorUnits))
    }

    public static func evaluate(
        _ plan: BudgetPlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> FinancialCalculationResult<[BudgetPeriodCalculation]> {
        guard read.ledger.planning.budgets.contains(plan) else { throw DomainValidationError.conflict }
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff,
            reportingCurrency: plan.budget.definition.currency)
        var selection = BudgetCalculationSelection()
        selection.rules = plan.rules
        return try BudgetEngine.evaluate(
            .init(
                budget: plan.budget, periods: plan.periods,
                ledger: read.ledger, selection: selection), context: context, current: read.basis)
    }
}
