extension BudgetEngine {
    static func validate(_ input: BudgetCalculationInput, context: FinancialCalculationContext) throws {
        try input.budget.metadata.require(spaceID: context.basis.spaceID)
        guard input.ledger.spaceID == context.basis.spaceID,
            input.ledger.generation == context.basis.storeGeneration
        else { throw DomainValidationError.conflict }
        try PlanningValidation.unique(input.periods.map(\.id))
        let effective = input.periods.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.definition.dates.start < $1.definition.dates.start }
        for pair in zip(effective, effective.dropFirst()) {
            guard pair.0.definition.dates.end < pair.1.definition.dates.start else {
                throw DomainValidationError.invalidValue("overlapping budget periods")
            }
        }
        for period in input.periods {
            try period.metadata.require(spaceID: context.basis.spaceID)
            guard period.budget.id == input.budget.id else { throw DomainValidationError.missingReference("budget") }
            for money in [period.definition.limit, period.definition.rollover.cap].compactMap({ $0 }) {
                try money.require(currency: input.budget.definition.currency)
            }
        }
        try validateMode(input)
        try validateAssociations(input, context: context)
        try PlanningValidation.unique(input.selection.rules.map(\.id))
        for rule in input.selection.rules {
            try rule.metadata.require(spaceID: context.basis.spaceID)
            guard rule.budget.id == input.budget.id else { throw DomainValidationError.missingReference("budget rule") }
        }
    }
    /// Cash assignment takes its capacity only from funding; an expense limit takes none.
    static func validateMode(_ input: BudgetCalculationInput) throws {
        switch input.budget.definition.mode {
        case .cashAssignment:
            let ignored = input.periods.filter { $0.metadata.state.hasFinancialEffect }.contains {
                $0.definition.limit != nil || $0.definition.rollover.mode != .none
            }
            guard !ignored else {
                throw DomainValidationError.invalidValue("cash assignment period limit or rollover")
            }
        case .expenseLimit:
            guard input.retained.cashFunding.isEmpty else {
                throw DomainValidationError.invalidValue("cash funding for an expense limit budget")
            }
        }
    }
    static func validateAssociations(_ input: BudgetCalculationInput, context: FinancialCalculationContext) throws {
        let periodIDs = Set(input.periods.map(\.id))
        guard Set(input.retained.closedBases.keys).isSubset(of: periodIDs),
            Set(input.retained.cashFunding.keys).isSubset(of: periodIDs)
        else {
            throw DomainValidationError.missingReference("budget retained period")
        }
        let closedIDs = Set(input.periods.filter { $0.definition.closedSnapshot != nil }.map(\.id))
        guard Set(input.retained.closedBases.keys).isSubset(of: closedIDs) else {
            throw DomainValidationError.invalidValue("budget closed basis without a closed snapshot")
        }
        try validateLinks(input, context: context)
        for source in input.retained.cashFunding.values { try source.funding.requireCurrent(context.basis) }
    }
    /// Requires every tag and context link to stay in the Space and to point at an existing ledger record.
    static func validateLinks(_ input: BudgetCalculationInput, context: FinancialCalculationContext) throws {
        let space = context.basis.spaceID
        let events = input.ledger.events
        let eventIDs = Set(events.map(\.id))
        let componentIDs = Set(events.flatMap(\.components).map(\.id))
        let splitIDs = Set(events.flatMap { $0.content.classifications }.map(\.id))
        for link in input.selection.tagLinks {
            try link.tag.require(spaceID: space)
            let exists: Bool
            switch link.target {
            case .event(let reference): exists = eventIDs.contains(reference.id)
            case .component(let reference): exists = componentIDs.contains(reference.id)
            case .split(let reference): exists = splitIDs.contains(reference.id)
            }
            guard link.target.spaceID == space, exists else {
                throw DomainValidationError.missingReference("budget tag target")
            }
        }
        try PlanningValidation.unique(input.selection.contextLinks.map(\.id))
        for link in input.selection.contextLinks {
            try link.metadata.require(spaceID: space)
            if case .event(let reference) = link.target {
                guard eventIDs.contains(reference.id) else {
                    throw DomainValidationError.missingReference("budget context target")
                }
            }
        }
    }
    static func spend(
        _ input: BudgetCalculationInput, index: BudgetSpendingIndex, period: BudgetPeriod,
        context: FinancialCalculationContext, gaps: inout [String]
    ) throws -> ExactQuantity {
        var total = PlanningEngineArithmetic.zero(input.budget.definition.currency)
        let spender = BudgetSpender(input: input, index: index, context: context)
        for entry in index.entries(in: period.definition.dates) {
            try spender.accumulate(entry, total: &total, gaps: &gaps)
        }
        return total
    }
    /// True when a part of an event counts as budget spending (F-035): an expense, a fee, a retained deposit, a
    /// refund, which reduces spending, or interest that is paid. Interest that is both paid and received throws.
    public static func consumption(_ part: EventComponent, event: LedgerEvent) throws -> Bool {
        if [.expense, .fee, .retainedDeposit, .refund].contains(part.purpose) { return true }
        guard part.purpose == .interest else { return false }
        let movements = event.movements.filter { $0.component.id == part.id }
        guard movements.allSatisfy({ $0.amount.isNegative }) || movements.allSatisfy({ $0.amount.isPositive }) else {
            throw DomainValidationError.invalidValue("budget mixed interest")
        }
        return movements.allSatisfy { $0.amount.isNegative }
    }
    static func add(
        _ money: Money, refund: Bool, context: FinancialCalculationContext,
        total: inout ExactQuantity, gaps: inout [String]
    ) throws {
        guard let converted = try context.converted(money, to: moneyCurrency(total)) else {
            gaps.append("\(BudgetPeriodCalculation.missingRateGap)\(money.currency.code)")
            return
        }
        total = try refund ? total.subtracting(converted) : total.adding(converted)
    }
    static func moneyCurrency(_ quantity: ExactQuantity) -> Currency? {
        guard case .money(let currency) = quantity.unit else { return nil }
        return currency
    }
    static func selected(
        _ rules: [BudgetRule], slice: BudgetSliceSelection, gaps: inout [String]
    ) throws -> Bool {
        let active = rules.filter { $0.metadata.state.hasFinancialEffect }
        let matching = active.filter {
            let select = $0.selection
            return (select.categories.isEmpty || !select.categories.isDisjoint(with: slice.categories))
                && (select.accounts.isEmpty || !select.accounts.isDisjoint(with: slice.accounts))
                && (select.tags.isEmpty || !select.tags.isDisjoint(with: slice.tags))
                && (select.contexts.isEmpty
                    || !select.contexts.isDisjoint(with: slice.contexts.union(slice.sharedContexts)))
        }
        // A budget has no share rule, so a match through an apportioned link cannot be counted.
        if matching.contains(where: {
            !$0.selection.contexts.isEmpty && $0.selection.contexts.isDisjoint(with: slice.contexts)
        }) {
            gaps.append("budget context share")
            return false
        }
        // The lowest rank wins, as in classification rules.
        guard let best = matching.map(\.rank).min() else {
            return !active.contains(where: { !$0.selection.excluded })
        }
        let top = matching.filter { $0.rank == best }
        let excludes = top.contains(where: { $0.selection.excluded })
        if excludes && top.contains(where: { !$0.selection.excluded }) { gaps.append("budget rule review") }
        return !excludes
    }
}

/// The inputs that every entry of one evaluation reads. The period total and the per-day spending both sum
/// through `accumulate`, so the days add up to the period total and a gap is the same gap.
struct BudgetSpender {
    let input: BudgetCalculationInput
    let index: BudgetSpendingIndex
    let context: FinancialCalculationContext

    /// Adds the selected, converted consumption of one entry to `total`. An entry without a day on the selected
    /// basis adds a gap instead.
    func accumulate(_ entry: BudgetSpendingIndex.Entry, total: inout ExactQuantity, gaps: inout [String]) throws {
        let event = entry.event
        guard entry.day != nil else {
            gaps.append("budget missing date \(event.id.rawValue)")
            return
        }
        for part in entry.consumed {
            let splits = event.content.classifications.filter { $0.component.id == part.id }
            let relatedAccounts = Set(
                event.movements.filter { $0.component.id == part.id }
                    .compactMap { index.accounts[$0.accountUnit.id] })
            let eventTargets = index.links.targets(event: event, component: part)
            let contexts = index.links.contexts(event: event)
            if splits.isEmpty {
                let slice = BudgetSliceSelection(
                    categories: [], accounts: relatedAccounts, tags: index.links.tags(eventTargets),
                    contexts: contexts.full, sharedContexts: contexts.shared)
                if try BudgetEngine.selected(input.selection.rules, slice: slice, gaps: &gaps) {
                    try BudgetEngine.add(
                        part.amount, refund: part.purpose == .refund, context: context, total: &total, gaps: &gaps)
                } else if part.purpose == .refund, index.restrictsByCategory {
                    gaps.append("budget unclassified refund \(part.id.rawValue)")
                }
            } else {
                for split in splits where split.metadata.state.hasFinancialEffect {
                    let target = ClassificationTarget.split(.init(spaceID: event.metadata.spaceID, id: split.id))
                    let slice = BudgetSliceSelection(
                        categories: index.categories(split.category),
                        accounts: relatedAccounts, tags: index.links.tags(eventTargets.union([target])),
                        contexts: contexts.full, sharedContexts: contexts.shared)
                    if try BudgetEngine.selected(input.selection.rules, slice: slice, gaps: &gaps) {
                        try BudgetEngine.add(
                            split.amount, refund: part.purpose == .refund,
                            context: context, total: &total, gaps: &gaps)
                    }
                }
            }
        }
    }
}

struct BudgetSliceSelection {
    let categories: Set<ScopedReference<Category>>
    let accounts: Set<ScopedReference<Account>>
    let tags: Set<ScopedReference<Tag>>
    let contexts: Set<ScopedReference<Context>>
    /// Contexts that reach the slice only through an apportioned link.
    let sharedContexts: Set<ScopedReference<Context>>
}
