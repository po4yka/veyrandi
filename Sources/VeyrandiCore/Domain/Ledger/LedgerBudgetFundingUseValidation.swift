extension LedgerBook {
    func requireBudgetFundingUse(_ review: ReviewedFundingUse) throws {
        guard let plan = planning.budgets.first(where: { $0.budget.id == review.budget.id }),
            plan.budget.metadata.state.isActive, plan.budget.definition.mode == .cashAssignment,
            let period = plan.periods.first(where: { $0.id == review.period.id }), period.metadata.state.isActive,
            let allocation = planning.allocations.first(where: { $0.id == review.use.allocation.id }),
            allocation.metadata.state.isActive, allocation.target == plan.fundingTarget,
            allocation.period == period.definition.dates
        else { throw DomainValidationError.conflict }
        try review.use.money.require(currency: plan.budget.definition.currency)
        try review.use.money.require(currency: allocation.assignment.money.currency)
        guard planning.targets.contains(where: { $0.id == allocation.target.id && $0.metadata.state.isActive }) else {
            throw DomainValidationError.invalidState("inactive funding target")
        }
        switch review.use.kind {
        case .consumed(let actual):
            try requireBudgetActual(actual, money: review.use.money, plan: plan, period: period, cutoff: review.cutoff)
        case .released: break
        case .reassigned: throw DomainValidationError.invalidValue("funding use requires destination review")
        }
    }

    private func requireBudgetActual(
        _ reference: ScopedReference<EventComponent>, money: Money, plan: BudgetPlan,
        period: BudgetPeriod, cutoff: FinancialDate
    ) throws {
        guard let event = events.first(where: { $0.components.contains(where: { $0.id == reference.id }) }),
            event.metadata.state.isActive, period.definition.dates.contains(event.dates.financialDate),
            event.dates.financialDate <= cutoff,
            let actual = event.components.first(where: { $0.id == reference.id }), actual.metadata.state.isActive,
            [.expense, .fee, .interest].contains(actual.purpose)
        else { throw DomainValidationError.invalidState("budget funding actual outside period") }
        try actual.amount.require(currency: money.currency)
        guard plan.rules.count == 1, let rule = plan.rules.first, rule.metadata.state.isActive,
            rule.selection.categories.count == 1, rule.selection.accounts.isEmpty, rule.selection.contexts.isEmpty,
            rule.selection.tags.isEmpty, !rule.selection.excluded,
            let category = rule.selection.categories.first,
            catalog.categories.contains(where: { $0.id == category.id && $0.metadata.state.isActive }),
            !event.content.annotations.excludedFromReports
        else { throw DomainValidationError.invalidState("budget funding category review required") }
        let splits = event.content.classifications.filter {
            $0.component == reference && $0.category == category && $0.metadata.state.hasFinancialEffect
        }
        let covered = try splits.reduce(Money(.zero, currency: money.currency)) { try $0.adding($1.amount) }
        guard covered.amount >= money.amount else {
            throw DomainValidationError.outOfRange("budget funding category coverage")
        }
    }
}
