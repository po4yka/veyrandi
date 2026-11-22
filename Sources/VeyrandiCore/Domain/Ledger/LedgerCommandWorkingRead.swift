import Foundation

struct LedgerCommandWorkingRead {
    let spaceID: SpaceID
    let historicalUnits: Set<EntityID<AccountUnit>>
    var accounts: [Account]
    var units: [AccountUnit]
    var openings: [AccountOpening]
    var events: [LedgerEvent]
    var trash: [LedgerTrashEntry]
    var categories: [Category]
    var tags: [Tag]
    var places: [Place]
    var rules: [ClassificationRule]
    var templates: [EntryTemplate]
    var counterparties: [Counterparty]
    var debts: [DebtPlan]
    var assets: [InvestmentAsset]
    var holdings: [InvestmentHoldingPlan]
    var noncash: [NoncashPosition]
    var snapshots: [CapitalSnapshot]
    var budgets: [BudgetPlan]
    var subscriptions: [SubscriptionPlan]
    var repeatingPayments: [RepeatingPaymentPlan]
    var targets: [FundingTarget]
    var goals: [SavingsGoal]
    var allocations: [FundingAllocation]
    var uses: [FundingUse]
    var reassignments: [FundingReassignment]
    let sourceBook: LedgerBook

    init(book: LedgerBook) {
        spaceID = book.spaceID
        historicalUnits = Set(
            book.openings.map(\.accountUnit.id) + book.events.flatMap { $0.movements.map(\.accountUnit.id) })
        accounts = book.accounts
        units = book.units
        openings = book.openings
        events = book.events
        trash = book.trash
        tags = book.catalog.tags
        places = book.catalog.places
        rules = book.catalog.rules
        templates = book.catalog.templates
        categories = book.catalog.categories
        counterparties = book.catalog.counterparties
        debts = book.capital.debts; assets = book.capital.assets; holdings = book.capital.holdings
        noncash = book.capital.noncash
        snapshots = book.capital.snapshots
        subscriptions = book.planning.subscriptions
        repeatingPayments = book.planning.repeatingPayments
        budgets = book.planning.budgets
        targets = book.planning.targets; goals = book.planning.goals
        allocations = book.planning.allocations; uses = book.planning.uses
        reassignments = book.planning.reassignments; sourceBook = book
    }

    func metadata(for target: LedgerEntityReference) -> RecordMetadata? {
        switch target {
        case .asset, .assetPosition, .debt, .noncashPosition, .capitalSnapshot: capitalMetadata(for: target)
        case .account(let ref): accounts.first { $0.id == ref.id }?.metadata
        case .unit(let ref): units.first { $0.id == ref.id }?.metadata
        case .opening(let ref): openings.first { $0.id == ref.id }?.metadata
        case .event(let ref): events.first { $0.id == ref.id }?.metadata
        case .category, .tag, .place, .rule, .template, .counterparty: catalogMetadata(for: target)
        case .subscription, .repeatingPayment, .budget, .fundingTarget, .goal, .fundingAllocation, .fundingUse:
            planningMetadata(for: target)
        default: nil
        }
    }

    // The closed command enum is applied exhaustively.
    // swiftlint:disable:next cyclomatic_complexity
    mutating func apply(
        _ operation: LedgerCommandOperation, command: ScopedReference<CommandResult>, at instant: Date
    ) throws {
        switch operation {
        case .investmentAsset, .investmentHolding, .reviewedInvestmentTrade, .reviewedInvestmentOpening:
            try updateInvestmentOwner(operation, at: instant)
        case .reviewedInvestmentReversal(let value):
            try acceptInvestmentReversal(value, command: command, at: instant)
        case .reviewedInvestmentAction(let value): try acceptInvestmentAction(value, at: instant)
        case .reviewedInvestmentActionReversal(let value):
            try acceptInvestmentActionReversal(value, command: command, at: instant)
        case .noncashPosition(let value): try updateNoncash(value, at: instant)
        case .capitalSnapshot(let value): try insertCapitalSnapshot(value, at: instant)
        case .debt, .reviewedDebtSettlement: try updateCapitalOwner(operation, at: instant)
        case .reviewedDebtSettlementChange(let value):
            try acceptDebtSettlementChange(value, command: command, at: instant)
        case .tag(let value): try updateTag(value, at: instant)
        case .place(let value): try updatePlace(value, at: instant)
        case .rule(let value): try updateRule(value, at: instant)
        case .template(let value): try updateTemplate(value, at: instant)
        case .reorderCategories(let ids): try reorderCategories(ids, at: instant)
        case .reorderAccounts(let ids): try reorderAccounts(ids, at: instant)
        case .account, .unit, .opening, .event, .category, .counterparty:
            try updateLedgerOwner(operation, at: instant)
        case .reviewedSubscription, .repeatingPayment, .budget, .fundingTarget, .goal, .receivedCashAssignment,
            .reviewedFundingUse, .reviewedPlanFundingUse, .reviewedFundingProposal, .reviewedFundingMove,
            .reviewedGoalRelease:
            try updatePlanningOwner(operation, at: instant)
        case .trashEvents(let ids):
            try removeEvents(ids, command: command, at: instant)
        case .restore(let id):
            try restoreEvents(id, at: instant)
        }
    }

    mutating func updateOpening(_ value: AccountOpening, at instant: Date) throws {
        let old = openings.first { $0.id == value.id }
        if let old, old.accountUnit.id != value.accountUnit.id {
            throw DomainValidationError.invalidState("historical opening unit")
        }
        let metadata = try rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        guard let unit = units.first(where: { $0.id == value.accountUnit.id }) else {
            throw DomainValidationError.missingReference("opening unit")
        }
        let updated = try AccountOpening(
            id: value.id, metadata: metadata, unit: unit, amount: value.amount, date: value.date)
        openings.upsert(updated, id: \.id)
    }

    mutating func updateEvent(_ value: LedgerEvent, at instant: Date) throws {
        let old = events.first { $0.id == value.id }
        if let old, !old.metadata.state.hasFinancialEffect {
            throw DomainValidationError.invalidState("correction of removed event")
        }
        if old?.isBilateralSide == true || (old != nil && value.isBilateralSide) {
            throw DomainValidationError.bilateralSideRequiresPairedCommand
        }
        if let old, isDistributionCash(old.id),
            old.movements != value.movements || old.dates.financialDate != value.dates.financialDate
                || old.components.map(\.purpose) != value.components.map(\.purpose)
                || old.components.map(\.amount) != value.components.map(\.amount)
        {
            throw DomainValidationError.invalidState("distribution cash requires reviewed command")
        }
        if let old, let row = value.bankImportRow, old.bankImportRow != row {
            throw DomainValidationError.conflict
        }
        try DepositReturnCash.validate(value, previous: old, events: events)
        let updated = try rebasedEvent(value, previous: old, at: instant)
        events.upsert(updated, id: \.id)
    }

    /// A distribution states its received cash, so a plain edit may not change the money of that event.
    private func isDistributionCash(_ event: EntityID<LedgerEvent>) -> Bool {
        assets.contains { asset in
            asset.actions.contains { action in
                guard case .positionDistribution(_, _, let cash) = action.kind else { return false }
                return action.metadata.state.hasFinancialEffect && cash.id == event
            }
        }
    }

    mutating func updateUnit(_ value: AccountUnit, at instant: Date) throws {
        let old = units.first { $0.id == value.id }
        if let old, old.account != value.account, unitHasHistory(old.id) {
            throw DomainValidationError.invalidState("historical unit account")
        }
        if let old, old.currency != value.currency, unitHasHistory(old.id) {
            throw DomainValidationError.invalidState("historical unit currency")
        }
        let metadata = try rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        let updated = try AccountUnit(
            id: value.id, metadata: metadata, account: value.account, currency: value.currency)
        units.upsert(updated, id: \.id)
    }

    func unitHasHistory(_ id: EntityID<AccountUnit>) -> Bool {
        historicalUnits.contains(id) || openings.contains { $0.accountUnit.id == id }
            || events.contains { $0.movements.contains { $0.accountUnit.id == id } }
    }

    mutating func updateAccount(_ value: Account, at instant: Date) throws {
        let old = accounts.first { $0.id == value.id }
        if let old, old.type != value.type {
            guard !units.contains(where: { $0.account.id == value.id && unitHasHistory($0.id) })
            else { throw DomainValidationError.invalidState("historical account type") }
        }
        let metadata = try rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        let updated = try Account(
            id: value.id, metadata: metadata, name: value.name, type: value.type, inclusion: value.inclusion,
            expiry: value.expiry)
        accounts.upsert(updated, id: \.id)
    }

    mutating func updateCategory(_ value: Category, at instant: Date) throws {
        let old = categories.first { $0.id == value.id }
        let metadata = try rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        let updated = try Category(
            id: value.id, metadata: metadata, name: value.name, parent: value.parent,
            applicability: value.applicability, icon: value.icon, color: value.color)
        categories.upsert(updated, id: \.id)
    }

    mutating func updateCounterparty(_ value: Counterparty, at instant: Date) throws {
        let old = counterparties.first { $0.id == value.id }
        let metadata = try rebasedMetadata(value.metadata, previous: old?.metadata, at: instant)
        let updated = try Counterparty(id: value.id, metadata: metadata, name: value.name, roles: value.roles)
        counterparties.upsert(updated, id: \.id)
    }

}

extension LedgerCommandWorkingRead {
    func rebasedMetadata(
        _ value: RecordMetadata, previous: RecordMetadata?, at instant: Date, state: LifecycleState? = nil
    ) throws -> RecordMetadata {
        if state == nil, !value.state.hasFinancialEffect {
            throw DomainValidationError.invalidState("direct removed record")
        }
        let revision = try previous.map { try $0.revision.advanced() } ?? .initial
        let createdAt = previous?.createdAt ?? value.createdAt
        guard instant >= (previous?.updatedAt ?? value.updatedAt) else {
            throw DomainValidationError.invalidValue("command timestamp precedes record update")
        }
        return try RecordMetadata(
            spaceID: spaceID, revision: revision, createdAt: createdAt,
            updatedAt: instant, state: state ?? value.state)
    }

    func rebasedEvent(
        _ value: LedgerEvent, previous: LedgerEvent?, at instant: Date, state: LifecycleState? = nil
    ) throws -> LedgerEvent {
        let metadata = try rebasedMetadata(value.metadata, previous: previous?.metadata, at: instant, state: state)
        let components = try value.components.map { part in
            try EventComponent(
                id: part.id,
                metadata: rebasedMetadata(
                    part.metadata, previous: previous?.components.first { $0.id == part.id }?.metadata,
                    at: instant, state: state), purpose: part.purpose, amount: part.amount,
                counterparty: part.counterparty)
        }
        let movements = try value.movements.map { movement in
            guard let unit = units.first(where: { $0.id == movement.accountUnit.id }) else {
                throw DomainValidationError.missingReference("movement unit")
            }
            return try AccountMovement(
                id: movement.id,
                metadata: rebasedMetadata(
                    movement.metadata, previous: previous?.movements.first { $0.id == movement.id }?.metadata,
                    at: instant, state: state), component: movement.component, unit: unit, amount: movement.amount)
        }
        let classifications = try value.content.classifications.map { split in
            try ClassificationSplit(
                id: split.id,
                metadata: rebasedMetadata(
                    split.metadata, previous: previous?.content.classifications.first { $0.id == split.id }?.metadata,
                    at: instant, state: state), component: split.component, amount: split.amount,
                category: split.category, note: split.note)
        }
        return try LedgerEvent(
            id: value.id, metadata: metadata, dates: value.dates,
            content: .init(
                components: components, movements: movements, classifications: classifications,
                tagLinks: value.content.tagLinks, annotations: value.content.annotations),
            bankImportRow: previous?.bankImportRow ?? value.bankImportRow)
    }
}

extension Array {
    /// Replaces the element with the same ID in place, so list order does not depend on edit history, or appends it.
    mutating func upsert<ID: Equatable>(_ value: Element, id: KeyPath<Element, ID>) {
        if let index = firstIndex(where: { $0[keyPath: id] == value[keyPath: id] }) {
            self[index] = value
        } else {
            append(value)
        }
    }
}

extension LedgerCommandWorkingRead {
    /// Pre-command history protects a unit currency whatever the order of the operations, so an earlier
    /// operation that rewrites an opening or event cannot hide the cause behind a currency mismatch.
    func requireStableHistoricalCurrencies(in operations: [LedgerCommandOperation]) throws {
        for case .unit(let value) in operations {
            guard let old = units.first(where: { $0.id == value.id }), old.currency != value.currency else { continue }
            if historicalUnits.contains(old.id) { throw DomainValidationError.invalidState("historical unit currency") }
        }
    }
}
