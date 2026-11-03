import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateBudget(_ value: BudgetPlan, at instant: Date) throws {
        let old = budgets.first { $0.budget.id == value.budget.id }
        try Self.requireClosedPeriodsKept(old, in: value)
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
                budget: rule.budget, rank: rule.rank, selection: rule.selection, limit: rule.limit)
        }
        let updated = try BudgetPlan(
            budget: owner, schedule: value.schedule, periods: periods, rules: rules,
            fundingTarget: value.fundingTarget, limitMoves: rebasedMoves(value, old: old, at: instant))
        budgets.upsert(updated, id: \.budget.id)
    }

    private func rebasedMoves(_ value: BudgetPlan, old: BudgetPlan?, at instant: Date) throws -> [BudgetLimitMove] {
        try value.limitMoves.map { move in
            try BudgetLimitMove(
                id: move.id,
                metadata: rebasedMetadata(
                    move.metadata, previous: old?.limitMoves.first { $0.id == move.id }?.metadata, at: instant),
                budget: move.budget, period: move.period, source: move.source, destination: move.destination,
                money: move.money)
        }
    }

    /// A closed period keeps its definition and its limit moves.
    private static func requireClosedPeriodsKept(_ old: BudgetPlan?, in value: BudgetPlan) throws {
        for closed in old?.periods ?? [] where closed.definition.closedSnapshot != nil {
            guard value.periods.contains(where: { $0.id == closed.id && $0.definition == closed.definition }) else {
                throw DomainValidationError.invalidState("closed budget period requires review")
            }
            let before = old?.limitMoves.filter { $0.period == closed.id } ?? []
            let after = value.limitMoves.filter { $0.period == closed.id }
            guard Set(before.map(\.movement)) == Set(after.map(\.movement)) else {
                throw DomainValidationError.invalidState("closed budget period requires review")
            }
        }
    }
}

extension BudgetLimitMove {
    /// The financial content of a move, without its revision metadata.
    fileprivate struct Movement: Hashable {
        let id: EntityID<BudgetLimitMove>
        let period: EntityID<BudgetPeriod>
        let source: EntityID<BudgetRule>
        let destination: EntityID<BudgetRule>
        let money: Money
    }

    fileprivate var movement: Movement {
        .init(id: id, period: period, source: source, destination: destination, money: money)
    }
}
