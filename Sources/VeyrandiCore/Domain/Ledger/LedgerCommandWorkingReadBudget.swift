import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateBudget(_ value: BudgetPlan, at instant: Date) throws {
        let old = budgets.first { $0.budget.id == value.budget.id }
        for closed in old?.periods ?? [] where closed.definition.closedSnapshot != nil {
            guard value.periods.contains(where: { $0.id == closed.id && $0.definition == closed.definition }) else {
                throw DomainValidationError.invalidState("closed budget period requires review")
            }
        }
        if let old, let target = old.fundingTarget {
            guard value.fundingTarget == target else {
                throw DomainValidationError.invalidState("cash budget target requires review")
            }
            for period in old.periods
            where allocations.contains(where: {
                $0.target == target && $0.period == period.definition.dates && $0.metadata.state.hasFinancialEffect
            }) {
                guard
                    value.periods.contains(where: {
                        $0.id == period.id && $0.definition.dates == period.definition.dates
                    })
                else {
                    throw DomainValidationError.invalidState("funded budget period requires review")
                }
            }
        }
        let owner = Budget(
            id: value.budget.id,
            metadata: try rebasedMetadata(value.budget.metadata, previous: old?.budget.metadata, at: instant),
            definition: value.budget.definition)
        let periods = try value.periods.map { period in
            try BudgetPeriod(
                id: period.id,
                metadata: rebasedMetadata(
                    period.metadata,
                    previous: old?.periods.first { $0.id == period.id }?.metadata, at: instant),
                budget: period.budget, definition: period.definition)
        }
        let rules = try value.rules.map { rule in
            try BudgetRule(
                id: rule.id,
                metadata: rebasedMetadata(
                    rule.metadata,
                    previous: old?.rules.first { $0.id == rule.id }?.metadata, at: instant),
                budget: rule.budget, rank: rule.rank, selection: rule.selection)
        }
        let updated = try BudgetPlan(
            budget: owner, schedule: value.schedule, periods: periods, rules: rules,
            fundingTarget: value.fundingTarget)
        budgets.upsert(updated, id: \.budget.id)
    }
}
