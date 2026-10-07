extension DebtEngine {
    public static func evaluatePortfolio(
        _ inputs: [DebtCalculationInput], context: FinancialCalculationContext,
        currentBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<[ScopedReference<Debt>: DebtPosition]> {
        try context.requireCurrent(currentBasis)
        guard inputs.count <= 4096 else { throw DomainValidationError.outOfRange("debt portfolio") }
        try PlanningValidation.unique(inputs.map { $0.debt.id })
        try DebtPortfolioValidation.validateActualCaps(inputs)
        var positions: [ScopedReference<Debt>: DebtPosition] = [:]
        var captured = context
        var gaps: [String] = []
        for input in inputs {
            let result = try evaluate(input, context: context, currentBasis: currentBasis)
            captured = try captured.capturing(result.context.inputs)
            gaps += result.gaps
            if let value = result.value {
                positions[ScopedReference(spaceID: context.basis.spaceID, id: input.debt.id)] = value
            }
        }
        return try FinancialCalculationResult(
            context: captured, formula: "debt-portfolio", value: positions, gaps: gaps)
    }
}

enum DebtPortfolioValidation {
    static func validateActualCaps(_ inputs: [DebtCalculationInput]) throws {
        try PlanningValidation.unique(inputs.flatMap { $0.settlements.map { $0.settlement.id } })
        var used: [ScopedReference<EventComponent>: Money] = [:]
        var linkedUses: [DebtActualSide: Money] = [:]
        for input in inputs where input.debt.metadata.state.hasFinancialEffect {
            for dated in input.settlements where dated.settlement.metadata.state.hasFinancialEffect {
                let parts = try DebtCalculationValidation.actualParts(dated)
                for part in parts {
                    guard
                        let component = input.events.flatMap(\.components).first(where: { $0.id == part.component.id })
                    else {
                        throw DomainValidationError.missingReference("debt portfolio actual")
                    }
                    try part.actualMoney.require(currency: component.amount.currency)
                    let total = try (used[part.component] ?? Money(.zero, currency: part.actualMoney.currency)).adding(
                        part.actualMoney)
                    guard total.amount <= component.amount.amount else {
                        throw DomainValidationError.outOfRange("global debt settlement cap")
                    }
                    used[part.component] = total
                    let event = input.events.first { $0.components.contains(where: { $0.id == part.component.id }) }
                    let movements = event?.movements.filter { $0.component.id == part.component.id } ?? []
                    let limit = try DebtCalculationValidation.actualLimit(
                        component: component, movements: movements, debt: input.debt)
                    let balanced =
                        movements.contains(where: { $0.amount.isPositive })
                        && movements.contains(where: { $0.amount.isNegative })
                    if let anchor = input.debt.definition.liabilityAccount, balanced {
                        let side = DebtActualSide(component: part.component, account: anchor)
                        let claimed = try (linkedUses[side] ?? Money(.zero, currency: limit.currency))
                            .adding(part.actualMoney)
                        guard claimed.amount <= limit.amount else {
                            throw DomainValidationError.outOfRange("global debt liability-side cap")
                        }
                        linkedUses[side] = claimed
                    }
                }
            }
        }
    }
}

private struct DebtActualSide: Hashable {
    let component: ScopedReference<EventComponent>
    let account: ScopedReference<AccountUnit>
}
