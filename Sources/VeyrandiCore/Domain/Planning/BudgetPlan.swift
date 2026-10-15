/// A saved anchored schedule. The horizon is the explicit window used to select complete cycles.
public struct BudgetSchedule: Hashable, Sendable {
    public let anchor: FinancialDate
    public let cycle: BudgetCycle
    public let horizon: FinancialDateRange
    public let limit: Money?
    public let rollover: BudgetRollover

    public init(
        anchor: FinancialDate, cycle: BudgetCycle, horizon: FinancialDateRange,
        limit: Money?, rollover: BudgetRollover
    ) throws {
        guard horizon.start == anchor else { throw DomainValidationError.invalidValue("budget horizon anchor") }
        if let limit { try PlanningValidation.nonnegative(limit); try limit.requireEntryPrecision() }
        if let cap = rollover.cap { try cap.requireEntryPrecision() }
        _ = try BudgetPeriodEngine.periods(anchor: anchor, cycle: cycle, within: horizon)
        self.anchor = anchor; self.cycle = cycle; self.horizon = horizon
        self.limit = limit; self.rollover = rollover
    }
}

/// The Budget is the revision owner of its schedule, periods and inclusion rules.
public struct BudgetPlan: Hashable, Sendable {
    public let budget: Budget
    public let schedule: BudgetSchedule
    public let periods: [BudgetPeriod]
    public let rules: [BudgetRule]
    public let fundingTarget: ScopedReference<FundingTarget>?

    public init(
        budget: Budget, schedule: BudgetSchedule, periods: [BudgetPeriod], rules: [BudgetRule] = [],
        fundingTarget: ScopedReference<FundingTarget>? = nil
    ) throws {
        let dates = try BudgetPeriodEngine.periods(
            anchor: schedule.anchor, cycle: schedule.cycle, within: schedule.horizon)
        guard periods.map({ $0.definition.dates }) == dates else {
            throw DomainValidationError.invalidValue("budget scheduled periods")
        }
        try PlanningValidation.unique(periods.map(\.id))
        try PlanningValidation.unique(rules.map(\.id))
        let reference = ScopedReference<Budget>(spaceID: budget.metadata.spaceID, id: budget.id)
        for period in periods {
            try period.metadata.require(spaceID: reference.spaceID)
            guard period.budget == reference, period.definition.limit == schedule.limit,
                period.definition.rollover == schedule.rollover
            else { throw DomainValidationError.invalidValue("budget period policy") }
        }
        for rule in rules {
            try rule.metadata.require(spaceID: reference.spaceID)
            guard rule.budget == reference else { throw DomainValidationError.missingReference("budget rule owner") }
        }
        for money in [schedule.limit, schedule.rollover.cap].compactMap({ $0 }) {
            try money.require(currency: budget.definition.currency)
        }
        try fundingTarget?.require(spaceID: budget.metadata.spaceID)
        if budget.definition.mode == .cashAssignment {
            guard fundingTarget != nil else { throw DomainValidationError.missingReference("budget funding target") }
            guard schedule.limit == nil, schedule.rollover.mode == .none, schedule.rollover.cap == nil else {
                throw DomainValidationError.invalidValue("cash assignment period limit or rollover")
            }
        }
        if budget.definition.mode == .expenseLimit, fundingTarget != nil {
            throw DomainValidationError.invalidValue("expense limit funding target")
        }
        self.budget = budget; self.schedule = schedule; self.periods = periods; self.rules = rules
        self.fundingTarget = fundingTarget
    }

    /// Reuses exact unchanged date ranges. A closed period cannot be silently removed or repriced.
    public static func make(
        budget: Budget, schedule: BudgetSchedule, retaining previous: BudgetPlan? = nil,
        fundingTarget: ScopedReference<FundingTarget>? = nil
    ) throws -> Self {
        if let previous {
            guard previous.budget.id == budget.id, previous.budget.metadata.spaceID == budget.metadata.spaceID else {
                throw DomainValidationError.scopeMismatch
            }
        }
        let ranges = try BudgetPeriodEngine.periods(
            anchor: schedule.anchor, cycle: schedule.cycle, within: schedule.horizon)
        let periods = try ranges.map { range in
            let prior = previous?.periods.first { $0.definition.dates == range }
            return try BudgetPeriod(
                id: prior?.id ?? .init(), metadata: prior?.metadata ?? budget.metadata,
                budget: .init(spaceID: budget.metadata.spaceID, id: budget.id),
                definition: .init(
                    dates: range, limit: schedule.limit, rollover: schedule.rollover,
                    closedSnapshot: prior?.definition.closedSnapshot))
        }
        for prior in previous?.periods ?? [] where prior.definition.closedSnapshot != nil {
            guard periods.contains(where: { $0.id == prior.id && $0.definition == prior.definition }) else {
                throw DomainValidationError.invalidState("closed budget period requires review")
            }
        }
        return try .init(
            budget: budget, schedule: schedule, periods: periods,
            rules: previous?.rules ?? [], fundingTarget: fundingTarget)
    }
}

/// Typed planning records share the ledger's accepted generation and atomic save.
public struct PlanningCatalog: Hashable, Sendable {
    public let budgets: [BudgetPlan]
    public let targets: [FundingTarget]
    public let goals: [SavingsGoal]
    public let allocations: [FundingAllocation]
    public let uses: [FundingUse]
    public let subscriptions: [SubscriptionPlan]
    public init(
        budgets: [BudgetPlan] = [], targets: [FundingTarget] = [], goals: [SavingsGoal] = [],
        allocations: [FundingAllocation] = [], uses: [FundingUse] = [], subscriptions: [SubscriptionPlan] = []
    ) {
        self.budgets = budgets; self.targets = targets; self.goals = goals; self.allocations = allocations
        self.uses = uses; self.subscriptions = subscriptions
    }

    func validate(spaceID: SpaceID, accounts: [Account], units: [AccountUnit], categories: [Category]) throws {
        try validateGoals(spaceID: spaceID, units: units)
        let accountIDs = Set(accounts.map(\.id))
        let categoryIDs = Set(categories.map(\.id))
        try PlanningValidation.unique(budgets.map { $0.budget.id })
        try PlanningValidation.unique(budgets.flatMap { $0.periods.map(\.id) })
        try PlanningValidation.unique(budgets.flatMap { $0.rules.map(\.id) })
        for plan in budgets {
            try plan.budget.metadata.require(spaceID: spaceID)
            if let reference = plan.fundingTarget {
                guard let target = targets.first(where: { $0.id == reference.id }),
                    target.definition.purpose == .envelope
                else {
                    throw DomainValidationError.missingReference("budget envelope target")
                }
            }
            for rule in plan.rules {
                for reference in rule.selection.accounts where !accountIDs.contains(reference.id) {
                    throw DomainValidationError.missingReference("budget account")
                }
                for reference in rule.selection.categories where !categoryIDs.contains(reference.id) {
                    throw DomainValidationError.missingReference("budget category")
                }
                guard rule.selection.tags.isEmpty, rule.selection.contexts.isEmpty else {
                    throw DomainValidationError.missingReference("budget tag or context owner")
                }
            }
        }
    }
}
