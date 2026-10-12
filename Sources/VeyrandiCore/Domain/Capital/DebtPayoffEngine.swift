import Foundation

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
        try validateRequest(request, cutoff: context.cutoff)
        var captured = context
        for loan in request.loans {
            captured = try captured.capturing(DebtInputCapture.inputs(loan.input))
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

    /// A loan that cannot be simulated, or a fee or budget outside the request, must fail instead of dropping out.
    private static func validateRequest(_ request: DebtPayoffRequest, cutoff: FinancialDate) throws {
        let last = request.dates.last ?? cutoff
        for loan in request.loans {
            let identity = loan.input.debt.id.rawValue.uuidString
            guard loan.input.debt.metadata.state.hasFinancialEffect else {
                throw DomainValidationError.invalidValue("payoff of an inactive debt: \(identity)")
            }
            guard loan.input.opened <= cutoff else {
                throw DomainValidationError.invalidValue("payoff of a debt opened after the cutoff: \(identity)")
            }
            guard loan.feesByDate.keys.allSatisfy({ $0 > cutoff && $0 <= last }) else {
                throw DomainValidationError.invalidValue("payoff fee date outside the request: \(identity)")
            }
        }
        let dates = Set(request.dates)
        guard request.budgets.keys.allSatisfy(dates.contains) else {
            throw DomainValidationError.invalidValue("payoff budget outside the request dates")
        }
    }
}
