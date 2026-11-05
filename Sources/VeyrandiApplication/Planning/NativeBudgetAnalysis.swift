public import VeyrandiCore

public struct NativeBudgetEvaluation: Hashable, Sendable {
    public let calculation: FinancialCalculationResult<[BudgetPeriodCalculation]>
    public let funding: FundingRun?
    public init(calculation: FinancialCalculationResult<[BudgetPeriodCalculation]>, funding: FundingRun?) {
        self.calculation = calculation; self.funding = funding
    }
}

/// A displayed budget and its financial inputs must belong to one accepted read.
public enum NativeBudgetAnalysis {
    public static func displayAmount(_ quantity: ExactQuantity) throws -> QuantizedMoney {
        guard case .money(let currency) = quantity.unit else {
            throw DomainValidationError.invalidValue("budget display quantity")
        }
        return try MoneyCalculations.quantize(quantity, using: DecimalQuantization(scale: currency.minorUnits))
    }

    public static func evaluate(
        _ plan: BudgetPlan, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis] = []
    ) throws -> NativeBudgetEvaluation {
        guard read.ledger.planning.budgets.contains(plan) else { throw DomainValidationError.conflict }
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff,
            reportingCurrency: plan.budget.definition.currency, rates: rates)
        var retained = BudgetRetainedBasis()
        let funding: FundingRun?
        if let target = plan.fundingTarget {
            var records = FundingRecords()
            records.targets = read.ledger.planning.targets
            records.allocations = read.ledger.planning.allocations
            records.uses = read.ledger.planning.uses; records.reassignments = read.ledger.planning.reassignments
            let captured = try read.fundingRead(
                cutoff: cutoff, reportingCurrency: plan.budget.definition.currency, records: records)
            let run = try FundingEngine.evaluate(read: captured, currentReadBasis: read.basis)
            for period in plan.periods { retained.cashFunding[period.id] = try .init(target: target, funding: run) }
            funding = run
        } else {
            funding = nil
        }
        var selection = BudgetCalculationSelection()
        selection.rules = plan.rules
        let calculation = try BudgetEngine.evaluate(
            .init(
                budget: plan.budget, periods: plan.periods,
                ledger: read.ledger, selection: selection, retained: retained), context: context, current: read.basis)
        return .init(calculation: calculation, funding: funding)
    }
}
