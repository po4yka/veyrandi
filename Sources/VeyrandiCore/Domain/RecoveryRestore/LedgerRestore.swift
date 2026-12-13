public struct LedgerRestoredBook: Hashable, Sendable {
    public let book: LedgerBook
    public let identityBindings: [EntityPointer: EntityPointer]

    public func reference<Entity: DomainEntity>(for source: ScopedReference<Entity>) throws -> ScopedReference<Entity> {
        guard let target = identityBindings[EntityPointer(source)], target.isTarget(Entity.self) else {
            throw DomainValidationError.missingReference("restored identity")
        }
        return .init(spaceID: target.spaceID, id: .init(target.rawValue))
    }
}

public enum LedgerRestore {
    public static func rebuild(_ source: LedgerBook, destination: SpaceID) throws -> LedgerRestoredBook {
        guard source.spaceID != destination,
            !source.execution.importedReceipts.contains(where: { $0.source.result.metadata.spaceID == destination })
        else { throw DomainValidationError.scopeMismatch }
        let mapper = LedgerRestoreMapper(source: source.spaceID, destination: destination)
        let accounts = try source.accounts.map(mapper.account)
        let units = try source.units.map(mapper.unit)
        let openings = try source.openings.map(mapper.opening)
        let events = try source.events.map(mapper.event)
        let catalog = try LedgerCatalog(
            categories: source.catalog.categories.map(mapper.category),
            counterparties: source.catalog.counterparties.map(mapper.counterparty),
            tags: source.catalog.tags.map(mapper.tag), rules: source.catalog.rules.map(mapper.rule),
            templates: source.catalog.templates.map(mapper.template), places: source.catalog.places.map(mapper.place))
        let capital = try LedgerCapitalCatalog(
            debts: source.capital.debts.map(mapper.debtPlan),
            assets: source.capital.assets.map(mapper.investmentAsset),
            holdings: source.capital.holdings.map(mapper.investmentHolding),
            noncash: source.capital.noncash.map(mapper.noncash),
            snapshots: source.capital.snapshots.map(mapper.capitalSnapshotRecord))
        let planning = try PlanningCatalog(
            budgets: source.planning.budgets.map(mapper.plan), targets: source.planning.targets.map(mapper.target),
            goals: source.planning.goals.map(mapper.goal),
            allocations: source.planning.allocations.map(mapper.allocation), uses: source.planning.uses.map(mapper.use),
            subscriptions: source.planning.subscriptions.map(mapper.subscriptionPlan),
            repeatingPayments: source.planning.repeatingPayments.map(mapper.repeatingPaymentPlan),
            reassignments: source.planning.reassignments.map(mapper.reassignment))
        let receipts =
            try source.execution.importedReceipts.map(mapper.importedReceipt)
            + source.journal.map { try mapper.receipt($0, sourceUnits: source.units) }
        let execution = try LedgerExecutionState(
            trash: source.trash.map(mapper.trash), revisions: source.revisions.map(mapper.revision),
            importedReceipts: receipts, purgedEventIDs: Set(source.execution.purgedEventIDs.map(mapper.id)),
            purgedOperationIDs: Set(
                source.execution.purgedOperationIDs.map {
                    mapper.id(EntityID<CommandReceipt>($0)).rawValue
                }))
        let book = try LedgerBook(
            spaceID: destination, accounts: accounts, units: units, openings: openings, events: events,
            reconciliations: source.reconciliations.map(mapper.reconciliation), catalog: catalog, planning: planning,
            capital: capital, execution: execution)
        return .init(book: book, identityBindings: mapper.bindings)
    }
}
