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
        let splitIDs = Set(input.ledger.events.flatMap { $0.content.classifications }.map(\.id))
        guard Set(input.selection.tags.keys).isSubset(of: splitIDs),
            Set(input.selection.contexts.keys).isSubset(of: splitIDs)
        else {
            throw DomainValidationError.missingReference("budget classification association")
        }
        for tag in input.selection.tags.values.flatMap({ $0 }) { try tag.require(spaceID: context.basis.spaceID) }
        for item in input.selection.contexts.values.flatMap({ $0 }) { try item.require(spaceID: context.basis.spaceID) }
        for source in input.retained.cashFunding.values { try source.funding.requireCurrent(context.basis) }
    }
    static func spend(
        _ input: BudgetCalculationInput, period: BudgetPeriod,
        context: FinancialCalculationContext, gaps: inout [String]
    ) throws -> ExactQuantity {
        var total = PlanningEngineArithmetic.zero(input.budget.definition.currency)
        let accounts = Dictionary(uniqueKeysWithValues: input.ledger.units.map { ($0.id, $0.account) })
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
                if splits.isEmpty {
                    let slice = BudgetSliceSelection(categories: [], accounts: relatedAccounts, tags: [], contexts: [])
                    if try selected(input.selection.rules, slice: slice, gaps: &gaps) {
                        try add(
                            part.amount, refund: part.purpose == .refund, context: context, total: &total, gaps: &gaps)
                    }
                } else {
                    for split in splits where split.metadata.state.hasFinancialEffect {
                        let slice = BudgetSliceSelection(
                            categories: categories(split.category, input: input), accounts: relatedAccounts,
                            tags: input.selection.tags[split.id] ?? [],
                            contexts: input.selection.contexts[split.id] ?? [])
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
        let active = rules.filter { $0.metadata.state.isActive }
        let matching = active.filter {
            let select = $0.selection
            return (select.categories.isEmpty || !select.categories.isDisjoint(with: slice.categories))
                && (select.accounts.isEmpty || !select.accounts.isDisjoint(with: slice.accounts))
                && (select.tags.isEmpty || !select.tags.isDisjoint(with: slice.tags))
                && (select.contexts.isEmpty || !select.contexts.isDisjoint(with: slice.contexts))
        }
        if let priority = matching.map(\.priority).max() {
            let top = matching.filter { $0.priority == priority }
            if Set(top.map { $0.selection.excluded }).count > 1 { gaps.append("budget rule review") }
        }
        if matching.contains(where: { $0.selection.excluded }) { return false }
        return !active.contains(where: { !$0.selection.excluded })
            || matching.contains(where: { !$0.selection.excluded })
    }
}

struct BudgetSliceSelection {
    let categories: Set<ScopedReference<Category>>
    let accounts: Set<ScopedReference<Account>>
    let tags: Set<ScopedReference<Tag>>
    let contexts: Set<ScopedReference<Context>>
}
