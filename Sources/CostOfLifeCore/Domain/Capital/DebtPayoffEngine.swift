public enum DebtPayoffEngine {
    public static func evaluate(
        _ request: DebtPayoffRequest, context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<DebtPayoffOutcome> {
        try context.requireCurrent(currentBasis)
        guard !request.loans.isEmpty, request.loans.count <= 128, !request.dates.isEmpty,
            request.dates.count <= 4096, request.dates == request.dates.sorted(),
            Set(request.dates).count == request.dates.count,
            request.dates.allSatisfy({ $0 > context.cutoff && context.cutoff.days(to: $0) <= 36600 })
        else {
            throw DomainValidationError.outOfRange("payoff dates or loans")
        }
        try PlanningValidation.unique(request.loans.map { $0.input.debt.id })
        var captured = context
        for loan in request.loans {
            captured = try captured.capturing(
                CapitalArithmetic.inputs([loan.input.debt])
                    + CapitalArithmetic.inputs(loan.input.terms)
                    + CapitalArithmetic.inputs(loan.input.settlements.map(\.settlement))
                    + CapitalArithmetic.inputs(loan.input.events))
        }
        let missingFX = try request.loans.first { loan in
            try context.converted(Money(.one, currency: loan.minimum.currency)) == nil
        }
        if let loan = missingFX {
            return try FinancialCalculationResult(
                context: captured, formula: "dated-debt-payoff", value: nil,
                gaps: ["missing payoff FX: " + loan.minimum.currency.code])
        }
        var state = try DebtPayoffState(request: request, context: context)
        try state.run()
        return try FinancialCalculationResult(
            context: captured, formula: "dated-debt-payoff",
            value: state.outcome(), gaps: state.gaps)
    }
}
