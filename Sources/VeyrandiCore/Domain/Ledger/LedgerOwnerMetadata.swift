protocol LedgerOwnerSource {
    var spaceID: SpaceID { get }
    var accounts: [Account] { get }
    var units: [AccountUnit] { get }
    var openings: [AccountOpening] { get }
    var reconciliations: [Reconciliation] { get }
    var catalog: LedgerCatalog { get }
    var capital: LedgerCapitalCatalog { get }
    var trash: [LedgerTrashEntry] { get }
    var planning: PlanningCatalog { get }
    func event(id: EntityID<LedgerEvent>) -> LedgerEvent?
}

extension LedgerBook: LedgerOwnerSource {
    public func metadata(for target: LedgerEntityReference) -> RecordMetadata? {
        metadata(for: target, owners: owners)
    }
}

extension LedgerCommandWorkingRead: LedgerOwnerSource {
    var catalog: LedgerCatalog {
        .init(
            categories: categories, counterparties: counterparties, tags: tags, rules: rules,
            templates: templates, places: places)
    }

    var planning: PlanningCatalog {
        .init(
            budgets: budgets, targets: targets, goals: goals, allocations: allocations, uses: uses,
            subscriptions: subscriptions, repeatingPayments: repeatingPayments, reassignments: reassignments)
    }

    var capital: LedgerCapitalCatalog {
        .init(debts: debts, assets: assets, holdings: holdings, noncash: noncash, snapshots: snapshots)
    }

    func event(id: EntityID<LedgerEvent>) -> LedgerEvent? { events.first { $0.id == id } }
}

extension LedgerOwnerSource {
    func metadata(
        for target: LedgerEntityReference, owners: [LedgerEntityReference: RecordMetadata]
    ) -> RecordMetadata? {
        guard target.spaceID == spaceID else { return nil }
        if case .event(let reference) = target { return event(id: reference.id)?.metadata }
        return owners[target]
    }

    func ownerMetadata() -> [LedgerEntityReference: RecordMetadata] {
        var index: [LedgerEntityReference: RecordMetadata] = [:]
        func add(_ reference: LedgerEntityReference, _ metadata: RecordMetadata) {
            if index[reference] == nil { index[reference] = metadata }
        }
        for (reference, metadata) in capitalMetadataEntries() { add(reference, metadata) }
        for entry in trash {
            for value in entry.snapshots { add(.snapshot(value), value.metadata) }
        }
        for value in accounts { add(.account(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in units { add(.unit(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in openings { add(.opening(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in reconciliations { add(.reconciliation(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for (reference, metadata) in catalogMetadataEntries() { add(reference, metadata) }
        for (reference, metadata) in planningMetadataEntries() { add(reference, metadata) }
        return index
    }

    private func capitalMetadataEntries() -> [(LedgerEntityReference, RecordMetadata)] {
        capital.assets.map { (.asset(.init(spaceID: spaceID, id: $0.asset.id)), $0.asset.metadata) }
            + capital.holdings.map {
                (.assetPosition(.init(spaceID: spaceID, id: $0.position.id)), $0.position.metadata)
            }
            + capital.debts.map { (.debt(.init(spaceID: spaceID, id: $0.debt.id)), $0.debt.metadata) }
            + capital.noncash.map { (.noncashPosition(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + capital.snapshots.map { (.capitalSnapshot(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
    }

    private func planningMetadataEntries() -> [(LedgerEntityReference, RecordMetadata)] {
        planning.subscriptions.map {
            (.subscription(.init(spaceID: spaceID, id: $0.subscription.id)), $0.subscription.metadata)
        }
            + planning.budgets.map { (.budget(.init(spaceID: spaceID, id: $0.budget.id)), $0.budget.metadata) }
            + planning.targets.map { (.fundingTarget(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + planning.goals.map { (.goal(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + planning.repeatingPayments.map {
                (.repeatingPayment(.init(spaceID: spaceID, id: $0.payment.id)), $0.payment.metadata)
            }
            + planning.allocations.map { (.fundingAllocation(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + planning.uses.map { (.fundingUse(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
    }

    private func catalogMetadataEntries() -> [(LedgerEntityReference, RecordMetadata)] {
        catalog.categories.map { (.category(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + catalog.tags.map { (.tag(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + catalog.places.map { (.place(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + catalog.rules.map { (.rule(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + catalog.templates.map { (.template(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + catalog.counterparties.map { (.counterparty(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
    }
}
