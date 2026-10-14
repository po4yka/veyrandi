public import Foundation

extension LedgerBook {
    public func applying(_ command: LedgerCommand, at instant: Date = Date()) throws -> LedgerCommandApplication {
        if let prior = journal.first(where: { $0.command.identity.operationID == command.identity.operationID }) {
            guard prior.command == command else { throw DomainValidationError.conflict }
            return LedgerCommandApplication(book: self, result: prior.result, replayed: true)
        }
        try requireSubscriptionReview(command, at: instant)
        try requireSingleRemoval(command)
        try requireInvestmentOpeningAlone(command)
        try requireInvestmentTradeAlone(command)
        try requireDebtRepaymentAlone(command)
        try requireReviewedFundingAlone(command)
        let targets = try commandTargets(command)
        guard Set(targets).count == targets.count else { throw DomainValidationError.duplicateIdentity }
        let existingTargets = Set(targets.filter { metadata(for: $0) != nil })
        let expected = command.identity.expectedRevisions
        guard Set(expected.map(\.target)) == existingTargets else { throw DomainValidationError.conflict }
        for entry in expected {
            try entry.target.requireLedgerSpace(spaceID)
            guard metadata(for: entry.target)?.revision == entry.revision else { throw DomainValidationError.conflict }
        }
        let resultID = EntityID<CommandResult>(command.identity.operationID)
        let resultReference = ScopedReference<CommandResult>(spaceID: spaceID, id: resultID)
        var next = LedgerCommandWorkingRead(book: self)
        try next.requireStableHistoricalCurrencies(in: command.operations)
        for operation in command.operations { try next.apply(operation, command: resultReference, at: instant) }
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: instant)
        let result = try CommandResult(
            id: resultID, metadata: metadata, identity: command.identity, outcome: .committed(targets))
        let record = try LedgerCommandRecord(command: command, result: result)
        let nextRevisions = try commandRevisions(
            command, targets: targets, next: next, resultReference: resultReference)
        let book = try LedgerBook(
            spaceID: spaceID, generation: generation.advanced(), accounts: next.accounts,
            units: next.units, openings: next.openings, events: next.events,
            catalog: .init(categories: next.categories, counterparties: next.counterparties),
            planning: .init(
                budgets: next.budgets, targets: next.targets, goals: next.goals, allocations: next.allocations,
                uses: next.uses, subscriptions: next.subscriptions),
            capital: .init(debts: next.debts, assets: next.assets, holdings: next.holdings),
            execution: .init(
                journal: journal + [record], trash: next.trash, revisions: nextRevisions,
                importedReceipts: execution.importedReceipts))
        return LedgerCommandApplication(book: book, result: result, replayed: false)
    }

    private func commandRevisions(
        _ command: LedgerCommand, targets: [LedgerEntityReference], next: LedgerCommandWorkingRead,
        resultReference: ScopedReference<CommandResult>
    ) throws -> [RevisionRecord] {
        var nextRevisions = revisions
        let lifecycleTargets = lifecycleTargets(of: command)
        for target in targets {
            guard let updated = next.metadata(for: target) else {
                throw DomainValidationError.missingReference("command target")
            }
            let change =
                command.detailedHistory && !lifecycleTargets.contains(target)
                ? detailedChange(target, next: next, reason: command.reason) : nil
            nextRevisions.append(
                try RevisionRecord(
                    target: target, revision: updated.revision,
                    command: resultReference, authorDeviceID: command.authorDeviceID, detailedChange: change))
        }
        return nextRevisions
    }

    func commandTargets(_ command: LedgerCommand) throws -> [LedgerEntityReference] {
        try command.operations.flatMap { operation -> [LedgerEntityReference] in
            switch operation {
            case .reviewedInvestmentTrade(let review):
                let position = LedgerEntityReference.assetPosition(
                    .init(spaceID: spaceID, id: review.source.position.id))
                let event = LedgerEntityReference.event(.init(spaceID: spaceID, id: review.event.id))
                return [position, event]
            case .reviewedDebtSettlement(let review):
                let debt = LedgerEntityReference.debt(.init(spaceID: spaceID, id: review.source.debt.id))
                let event = LedgerEntityReference.event(.init(spaceID: spaceID, id: review.event.id))
                return [debt, event]
            case .trashEvents(let ids):
                guard !ids.isEmpty else { throw DomainValidationError.invalidValue("empty event removal") }
                return ids.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }.map {
                    .event(.init(spaceID: spaceID, id: $0))
                }
            case .restore(let id):
                guard let entry = trash.first(where: { $0.group.id == id }) else {
                    throw DomainValidationError.missingReference("trash group")
                }
                return entry.priorEvents.map { .event(.init(spaceID: spaceID, id: $0.id)) }
            default:
                guard let reference = operation.directTarget else {
                    throw DomainValidationError.invalidValue("missing command target")
                }
                try reference.requireLedgerSpace(spaceID)
                return [reference]
            }
        }
    }

    /// Events that a trash or restore operation changes. They change only the lifecycle state, so they get no
    /// detailed change.
    private func lifecycleTargets(of command: LedgerCommand) -> Set<LedgerEntityReference> {
        var targets = Set<LedgerEntityReference>()
        for operation in command.operations {
            switch operation {
            case .trashEvents(let ids):
                for id in ids { targets.insert(.event(.init(spaceID: spaceID, id: id))) }
            case .restore(let id):
                for prior in trash.first(where: { $0.group.id == id })?.priorEvents ?? [] {
                    targets.insert(.event(.init(spaceID: spaceID, id: prior.id)))
                }
            default: break
            }
        }
        return targets
    }

    func metadata(for target: LedgerEntityReference) -> RecordMetadata? {
        switch target {
        case .asset, .assetPosition, .debt: capitalMetadata(for: target)
        case .account(let ref): accounts.first { $0.id == ref.id }?.metadata
        case .unit(let ref): units.first { $0.id == ref.id }?.metadata
        case .opening(let ref): openings.first { $0.id == ref.id }?.metadata
        case .event(let ref): events.first { $0.id == ref.id }?.metadata
        case .category(let ref): catalog.categories.first { $0.id == ref.id }?.metadata
        case .counterparty(let ref): catalog.counterparties.first { $0.id == ref.id }?.metadata
        case .subscription, .budget, .fundingTarget, .goal, .fundingAllocation, .fundingUse:
            planningMetadata(for: target)
        default: nil
        }
    }

    /// Metadata of every entity by reference, built once per read. The first record wins on a duplicate ID.
    func metadataIndex() -> [LedgerEntityReference: RecordMetadata] {
        var index: [LedgerEntityReference: RecordMetadata] = [:]
        func add(_ reference: LedgerEntityReference, _ metadata: RecordMetadata) {
            if index[reference] == nil { index[reference] = metadata }
        }
        for value in capital.assets { add(.asset(.init(spaceID: spaceID, id: value.asset.id)), value.asset.metadata) }
        for value in capital.holdings {
            add(.assetPosition(.init(spaceID: spaceID, id: value.position.id)), value.position.metadata)
        }
        for value in capital.debts { add(.debt(.init(spaceID: spaceID, id: value.debt.id)), value.debt.metadata) }
        for value in accounts { add(.account(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in units { add(.unit(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in openings { add(.opening(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in events { add(.event(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in catalog.categories { add(.category(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in catalog.counterparties {
            add(.counterparty(.init(spaceID: spaceID, id: value.id)), value.metadata)
        }
        for (reference, metadata) in planningMetadataEntries() { add(reference, metadata) }
        return index
    }

    private func planningMetadataEntries() -> [(LedgerEntityReference, RecordMetadata)] {
        planning.subscriptions.map {
            (.subscription(.init(spaceID: spaceID, id: $0.subscription.id)), $0.subscription.metadata)
        }
            + planning.budgets.map { (.budget(.init(spaceID: spaceID, id: $0.budget.id)), $0.budget.metadata) }
            + planning.targets.map { (.fundingTarget(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + planning.goals.map { (.goal(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + planning.allocations.map { (.fundingAllocation(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
            + planning.uses.map { (.fundingUse(.init(spaceID: spaceID, id: $0.id)), $0.metadata) }
    }

    private func detailedChange(
        _ target: LedgerEntityReference, next: LedgerCommandWorkingRead, reason: String?
    ) -> DetailedRevisionChange? {
        let before: LedgerRevisionSnapshot?
        let after: LedgerRevisionSnapshot?
        switch target {
        case .asset, .assetPosition, .debt:
            return capitalOwnerChange(target, next: next, reason: reason)
        case .subscription, .budget, .fundingTarget, .goal, .fundingAllocation:
            return planningOwnerChange(target, next: next, reason: reason)
        case .event(let ref):
            before = events.first { $0.id == ref.id }.map { .event($0.content, $0.dates) }
            after = next.events.first { $0.id == ref.id }.map { .event($0.content, $0.dates) }
        case .opening(let ref):
            before = openings.first { $0.id == ref.id }.map { .opening($0.amount, $0.date) }
            after = next.openings.first { $0.id == ref.id }.map { .opening($0.amount, $0.date) }
        case .account(let ref):
            before = accounts.first { $0.id == ref.id }.map {
                .account(name: $0.name, type: $0.type, inclusion: $0.inclusion)
            }
            after = next.accounts.first { $0.id == ref.id }.map {
                .account(name: $0.name, type: $0.type, inclusion: $0.inclusion)
            }
        case .unit(let ref):
            before = units.first { $0.id == ref.id }.map { .unit(account: $0.account, currency: $0.currency) }
            after = next.units.first { $0.id == ref.id }.map { .unit(account: $0.account, currency: $0.currency) }
        case .category(let ref):
            before = catalog.categories.first { $0.id == ref.id }.map {
                .category(name: $0.name, parent: $0.parent, applicability: $0.applicability)
            }
            after = next.categories.first { $0.id == ref.id }.map {
                .category(name: $0.name, parent: $0.parent, applicability: $0.applicability)
            }
        case .counterparty(let ref):
            before = catalog.counterparties.first { $0.id == ref.id }.map {
                .counterparty(name: $0.name, roles: $0.roles)
            }
            after = next.counterparties.first { $0.id == ref.id }.map { .counterparty(name: $0.name, roles: $0.roles) }
        default: return nil
        }
        guard let before, let after, before != after else { return nil }
        return DetailedRevisionChange(before: before, after: after, reason: reason)
    }
}

extension LedgerEntityReference {
    func requireLedgerSpace(_ expected: SpaceID) throws {
        guard spaceID == expected else { throw DomainValidationError.scopeMismatch }
    }
}

extension LedgerBook {
    /// A trash group takes the ID of the command result, so a command can hold only one removal.
    private func requireSingleRemoval(_ command: LedgerCommand) throws {
        let removals = command.operations.filter { if case .trashEvents = $0 { true } else { false } }
        guard removals.count <= 1 else { throw DomainValidationError.invalidValue("multiple event removals") }
    }
}
