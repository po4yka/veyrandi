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
            let ignored = input.periods.contains {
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
        _ input: BudgetCalculationInput, period: BudgetPeriod,
        context: FinancialCalculationContext, gaps: inout [String]
    ) throws -> ExactQuantity {
        var total = PlanningEngineArithmetic.zero(input.budget.definition.currency)
        let accounts = Dictionary(uniqueKeysWithValues: input.ledger.units.map { ($0.id, $0.account) })
        let links = BudgetLinkIndex(input.selection)
        let restrictsByCategory = input.selection.rules.contains {
            $0.metadata.state.hasFinancialEffect && !$0.selection.excluded && !$0.selection.categories.isEmpty
        }
        for event in input.ledger.events where event.metadata.state.hasFinancialEffect {
            guard event.dates.financialDate <= context.cutoff else { continue }
            guard let day = event.dates.day(for: input.selection.dateBasis) else {
                if try event.components.contains(where: { try consumption($0, event: event) }) {
                    gaps.append("budget missing date \(event.id.rawValue)")
                }
                continue
            }
            guard period.definition.dates.contains(day), day <= context.cutoff else { continue }
            for part in event.components {
                guard try consumption(part, event: event) else { continue }
                let splits = event.content.classifications.filter { $0.component.id == part.id }
                let relatedAccounts = Set(
                    event.movements.filter { $0.component.id == part.id }
                        .compactMap { accounts[$0.accountUnit.id] })
                let eventTargets = links.targets(event: event, component: part)
                let contexts = links.contexts(event: event)
                if splits.isEmpty {
                    let slice = BudgetSliceSelection(
                        categories: [], accounts: relatedAccounts, tags: links.tags(eventTargets),
                        contexts: contexts.full, sharedContexts: contexts.shared)
                    if try selected(input.selection.rules, slice: slice, gaps: &gaps) {
                        try add(
                            part.amount, refund: part.purpose == .refund, context: context, total: &total, gaps: &gaps)
                    } else if part.purpose == .refund, restrictsByCategory {
                        gaps.append("budget unclassified refund \(part.id.rawValue)")
                    }
                } else {
                    for split in splits where split.metadata.state.hasFinancialEffect {
                        let slice = BudgetSliceSelection(
                            categories: categories(split.category, input: input), accounts: relatedAccounts,
                            tags: links.tags(
                                eventTargets.union([.split(.init(spaceID: event.metadata.spaceID, id: split.id))])),
                            contexts: contexts.full, sharedContexts: contexts.shared)
                        if try selected(input.selection.rules, slice: slice, gaps: &gaps) {
                            try add(
                                split.amount, refund: part.purpose == .refund,
                                context: context, total: &total, gaps: &gaps)
                        }
                    }
                }
            }
        }
        return total
    }
    static func categories(_ category: ScopedReference<Category>?, input: BudgetCalculationInput) -> Set<
        ScopedReference<Category>
    > {
        guard let category else { return [] }
        var selected: Set<ScopedReference<Category>> = [category]
        guard input.selection.includeCategoryDescendants else { return selected }
        let records = Dictionary(uniqueKeysWithValues: input.ledger.catalog.categories.map { ($0.id, $0) })
        var current = records[category.id]
        while let parent = current?.parent, selected.insert(parent).inserted {
            current = records[parent.id]
        }
        return selected
    }
    static func consumption(_ part: EventComponent, event: LedgerEvent) throws -> Bool {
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
            gaps.append("budget FX \(money.currency.code)")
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
        // The lowest priority number wins, as in classification rules.
        guard let priority = matching.map(\.priority).min() else {
            return !active.contains(where: { !$0.selection.excluded })
        }
        let top = matching.filter { $0.priority == priority }
        let excludes = top.contains(where: { $0.selection.excluded })
        if excludes && top.contains(where: { !$0.selection.excluded }) { gaps.append("budget rule review") }
        return !excludes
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

/// Tag and context links of one evaluation, indexed by target.
struct BudgetLinkIndex {
    private let tagsByTarget: [ClassificationTarget: Set<ScopedReference<Tag>>]
    private let contextsByEvent:
        [EntityID<LedgerEvent>: (full: Set<ScopedReference<Context>>, shared: Set<ScopedReference<Context>>)]

    init(_ selection: BudgetCalculationSelection) {
        tagsByTarget = Dictionary(grouping: selection.tagLinks, by: \.target).mapValues { Set($0.map(\.tag)) }
        var contexts:
            [EntityID<LedgerEvent>: (full: Set<ScopedReference<Context>>, shared: Set<ScopedReference<Context>>)] = [:]
        for link in selection.contextLinks where link.metadata.state.hasFinancialEffect {
            guard case .event(let reference) = link.target else { continue }
            var entry = contexts[reference.id] ?? ([], [])
            if link.attribution == .fullReference {
                entry.full.insert(link.context)
            } else {
                entry.shared.insert(link.context)
            }
            contexts[reference.id] = entry
        }
        contextsByEvent = contexts
    }

    func targets(event: LedgerEvent, component: EventComponent) -> Set<ClassificationTarget> {
        let space = event.metadata.spaceID
        return [.event(.init(spaceID: space, id: event.id)), .component(.init(spaceID: space, id: component.id))]
    }

    func tags(_ targets: Set<ClassificationTarget>) -> Set<ScopedReference<Tag>> {
        targets.reduce(into: []) { $0.formUnion(tagsByTarget[$1] ?? []) }
    }

    func contexts(event: LedgerEvent) -> (full: Set<ScopedReference<Context>>, shared: Set<ScopedReference<Context>>) {
        let entry = contextsByEvent[event.id] ?? ([], [])
        return (entry.full, entry.shared.subtracting(entry.full))
    }
}
