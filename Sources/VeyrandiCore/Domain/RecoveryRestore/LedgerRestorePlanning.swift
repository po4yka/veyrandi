extension LedgerRestoreMapper {
    func plan(_ value: BudgetPlan) throws -> BudgetPlan {
        let budget = Budget(
            id: id(value.budget.id), metadata: try metadata(value.budget.metadata), definition: value.budget.definition)
        let periods = try value.periods.map { period in
            try BudgetPeriod(
                id: id(period.id), metadata: metadata(period.metadata), budget: reference(period.budget),
                definition: .init(
                    dates: period.definition.dates, limit: period.definition.limit,
                    rollover: period.definition.rollover,
                    closedSnapshot: period.definition.closedSnapshot.map(reference)))
        }
        let rules = try value.rules.map { rule in
            try BudgetRule(
                id: id(rule.id), metadata: metadata(rule.metadata), budget: reference(rule.budget), rank: rule.rank,
                selection: .init(
                    categories: Set(rule.selection.categories.map(reference)),
                    tags: Set(rule.selection.tags.map(reference)),
                    accounts: Set(rule.selection.accounts.map(reference)),
                    contexts: Set(rule.selection.contexts.map(reference)),
                    excluded: rule.selection.excluded), limit: rule.limit)
        }
        let moves = try value.limitMoves.map { move in
            try BudgetLimitMove(
                id: id(move.id), metadata: metadata(move.metadata), budget: reference(move.budget),
                period: id(move.period), source: id(move.source), destination: id(move.destination), money: move.money)
        }
        return try .init(
            budget: budget, schedule: value.schedule, periods: periods, rules: rules,
            fundingTarget: value.fundingTarget.map(reference), limitMoves: moves)
    }
    func target(_ value: FundingTarget) throws -> FundingTarget {
        let policy: ContributionPolicy
        switch value.definition.policy {
        case .recurring(let rule): policy = .recurring(try reference(rule))
        default: policy = value.definition.policy
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), name: value.name,
            definition: .init(
                purpose: value.definition.purpose, target: value.definition.target, policy: policy,
                priority: value.definition.priority, minimumReserve: value.definition.minimumReserve))
    }
    func goal(_ value: SavingsGoal) throws -> SavingsGoal {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), target: reference(value.target),
            account: value.account.map(reference), image: value.image.map(reference))
    }
    func allocation(_ value: FundingAllocation) throws -> FundingAllocation {
        let source: FundingSource
        switch value.assignment.source {
        case .pool: source = .pool
        case .accountUnit(let unit): source = .accountUnit(try reference(unit))
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), target: reference(value.target),
            assignment: .init(
                money: value.assignment.money, source: source, protected: value.assignment.protected,
                targetEstimate: value.assignment.targetEstimate, exchangeRate: value.assignment.exchangeRate.map(rate)),
            period: value.period)
    }
}
