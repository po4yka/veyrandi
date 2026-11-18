/// Moves envelope capacity from one envelope to another for one period. The budget total does not change.
public struct BudgetLimitMove: DomainEntity, Hashable, Sendable {
    public static let stableTag = "BudgetLimitMove"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let budget: ScopedReference<Budget>
    public let period: EntityID<BudgetPeriod>
    public let source: EntityID<BudgetRule>
    public let destination: EntityID<BudgetRule>
    public let money: Money

    public init(
        id: EntityID<Self> = EntityID(), metadata: RecordMetadata, budget: ScopedReference<Budget>,
        period: EntityID<BudgetPeriod>, source: EntityID<BudgetRule>, destination: EntityID<BudgetRule>,
        money: Money
    ) throws {
        try budget.require(spaceID: metadata.spaceID)
        try money.requirePositive()
        try money.requireEntryPrecision()
        guard source != destination else { throw DomainValidationError.invalidValue("budget limit move route") }
        self.id = id
        self.metadata = metadata
        self.budget = budget
        self.period = period
        self.source = source
        self.destination = destination
        self.money = money
    }
}

extension BudgetPlan {
    /// True when the rules are category envelopes with their own limits.
    public var hasEnvelopes: Bool { rules.contains { $0.limit != nil && $0.metadata.state.hasFinancialEffect } }

    /// The envelope limit plus the incoming and minus the outgoing moves of the period.
    public func envelopeCapacity(rule: EntityID<BudgetRule>, period: EntityID<BudgetPeriod>) throws -> Money {
        guard let envelope = rules.first(where: { $0.id == rule && $0.metadata.state.hasFinancialEffect }),
            let limit = envelope.limit
        else {
            throw DomainValidationError.missingReference("budget envelope")
        }
        guard periods.contains(where: { $0.id == period }) else {
            throw DomainValidationError.missingReference("budget period")
        }
        // A move counts only between two live envelopes, so the capacities of a period add up to the limits.
        let live = Set(rules.filter { $0.limit != nil && $0.metadata.state.hasFinancialEffect }.map(\.id))
        var capacity = limit
        for move in limitMoves
        where move.period == period && move.metadata.state.hasFinancialEffect && live.contains(move.source)
            && live.contains(move.destination)
        {
            if move.destination == rule { capacity = try capacity.adding(move.money) }
            if move.source == rule { capacity = try capacity.subtracting(move.money) }
        }
        return capacity
    }

    static func validateEnvelopes(
        budget: Budget, schedule: BudgetSchedule, rules: [BudgetRule]
    ) throws {
        // A rule without financial effect is no envelope: the engine ignores it, so the total ignores it too.
        let rules = rules.filter { $0.metadata.state.hasFinancialEffect }
        guard rules.contains(where: { $0.limit != nil }) else { return }
        guard budget.definition.mode == .expenseLimit else {
            throw DomainValidationError.invalidValue("cash budget rule limit")
        }
        guard rules.allSatisfy(\.isEnvelope) else { throw DomainValidationError.invalidValue("budget envelope shape") }
        let categories = rules.flatMap(\.selection.categories)
        guard Set(categories).count == categories.count else {
            throw DomainValidationError.invalidValue("budget envelope category")
        }
        var total = Money(.zero, currency: budget.definition.currency)
        for limit in rules.compactMap(\.limit) {
            try limit.require(currency: budget.definition.currency)
            guard limit.isPositive else { throw DomainValidationError.outOfRange("budget envelope limit") }
            total = try total.adding(limit)
        }
        guard schedule.limit == total else { throw DomainValidationError.invalidValue("budget envelope total") }
    }

    static func validateMoves(
        _ moves: [BudgetLimitMove], owner: ScopedReference<Budget>, currency: Currency,
        periods: [BudgetPeriod], rules: [BudgetRule]
    ) throws {
        guard !moves.isEmpty else { return }
        guard rules.contains(where: { $0.limit != nil }) else {
            throw DomainValidationError.invalidValue("budget limit move without envelopes")
        }
        try PlanningValidation.unique(moves.map(\.id))
        let envelopes = Set(rules.map(\.id))
        for move in moves {
            try move.metadata.require(spaceID: owner.spaceID)
            guard move.budget == owner else { throw DomainValidationError.missingReference("budget limit move owner") }
            guard periods.contains(where: { $0.id == move.period }) else {
                throw DomainValidationError.missingReference("budget limit move period")
            }
            guard envelopes.contains(move.source), envelopes.contains(move.destination) else {
                throw DomainValidationError.missingReference("budget limit move envelope")
            }
            try move.money.require(currency: currency)
        }
    }

    func requireNonnegativeEnvelopeCapacity() throws {
        for period in Set(limitMoves.map(\.period)) {
            for rule in rules where rule.metadata.state.hasFinancialEffect {
                guard try !envelopeCapacity(rule: rule.id, period: period).isNegative else {
                    throw DomainValidationError.outOfRange("budget envelope capacity")
                }
            }
        }
    }

    /// Keeps the moves of retained periods whose envelopes still exist. A closed period keeps every move.
    static func retainedMoves(
        _ previous: BudgetPlan?, periods: [BudgetPeriod], rules: [BudgetRule]
    ) throws -> [BudgetLimitMove] {
        guard let previous else { return [] }
        let periodIDs = Set(periods.map(\.id))
        let envelopes = Set(rules.filter { $0.limit != nil }.map(\.id))
        let closed = Set(previous.periods.filter { $0.definition.closedSnapshot != nil }.map(\.id))
        return try previous.limitMoves.filter { move in
            let kept =
                periodIDs.contains(move.period) && envelopes.contains(move.source)
                && envelopes.contains(move.destination)
            if !kept, closed.contains(move.period) {
                throw DomainValidationError.invalidState("closed budget period requires review")
            }
            return kept
        }
    }
}

extension Category {
    /// The parent of `id`, then its parent, and so on, nearest first. A missing parent or a cycle ends the list.
    public static func ancestors(
        of id: EntityID<Category>, in lookup: [EntityID<Category>: Category]
    ) -> [EntityID<Category>] {
        var result: [EntityID<Category>] = []
        var seen: Set<EntityID<Category>> = [id]
        var current = lookup[id]?.parent?.id
        while let next = current, seen.insert(next).inserted {
            result.append(next)
            current = lookup[next]?.parent?.id
        }
        return result
    }
}

extension PlanningCatalog {
    /// An envelope of a category counts its descendants, so no envelope category is an ancestor of another one in
    /// the same budget. Otherwise the spending of the child counts twice.
    static func validateEnvelopeLineage(_ plan: BudgetPlan, categories: [EntityID<Category>: Category]) throws {
        guard plan.hasEnvelopes else { return }
        let used = Set(
            plan.rules.filter { $0.metadata.state.hasFinancialEffect }.flatMap { $0.selection.categories.map(\.id) })
        for id in used where Category.ancestors(of: id, in: categories).contains(where: used.contains) {
            throw DomainValidationError.invalidValue("budget envelope category")
        }
    }
}
