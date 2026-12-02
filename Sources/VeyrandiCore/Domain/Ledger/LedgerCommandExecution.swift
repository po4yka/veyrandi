public import Foundation

extension LedgerBook {
    public func applying(_ command: LedgerCommand, at instant: Date = Date()) throws -> LedgerCommandApplication {
        try applying(command, at: instant, validateCompleteBook: false)
    }

    func applying(_ command: LedgerCommand, at instant: Date, validateCompleteBook: Bool) throws
        -> LedgerCommandApplication
    {
        guard !execution.purgedOperationIDs.contains(command.identity.operationID) else {
            throw DomainValidationError.conflict
        }
        if let prior = journal.first(where: { $0.command.identity.operationID == command.identity.operationID }) {
            guard prior.command == command else { throw DomainValidationError.conflict }
            return LedgerCommandApplication(book: self, result: prior.result, replayed: true)
        }
        if !validateCompleteBook, let added = try appendingPlainExpense(command, at: instant) { return added }
        try validateBatch(command, at: instant)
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
        next.agentCommand = command.agentReceipt != nil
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
            units: next.units, openings: next.openings, events: next.events, reconciliations: next.reconciliations,
            catalog: .init(
                categories: next.categories, counterparties: next.counterparties, tags: next.tags, rules: next.rules,
                templates: next.templates, places: next.places),
            planning: .init(
                budgets: next.budgets, targets: next.targets, goals: next.goals, allocations: next.allocations,
                uses: next.uses, subscriptions: next.subscriptions, repeatingPayments: next.repeatingPayments,
                reassignments: next.reassignments),
            capital: next.capitalCatalog,
            execution: .init(
                journal: journal + [record], trash: next.trash, revisions: nextRevisions,
                importedReceipts: execution.importedReceipts, purgedEventIDs: execution.purgedEventIDs,
                purgedOperationIDs: execution.purgedOperationIDs))
        return LedgerCommandApplication(book: book, result: result, replayed: false)
    }

    public func requiredPermissions(for command: LedgerCommand) throws -> Set<SpacePermission> {
        let existing = Set(command.identity.expectedRevisions.map(\.target))
        var permissions: Set<SpacePermission> = []
        for operation in command.operations {
            switch operation {
            case .trashEvents: permissions.insert(.delete)
            case .restore: permissions.insert(.restoreEvent)
            default:
                for target in try targets(of: operation) {
                    permissions.insert(existing.contains(target) ? .edit : .create)
                }
                switch operation {
                case .reviewedInvestmentReversal, .reviewedInvestmentActionReversal:
                    permissions.insert(.delete)
                case .reviewedDebtSettlementChange(let review):
                    if case .reversal = review.change { permissions.insert(.delete) }
                default: break
                }
            }
        }
        return permissions
    }

    private func commandRevisions(
        _ command: LedgerCommand, targets: [LedgerEntityReference], next: LedgerCommandWorkingRead,
        resultReference: ScopedReference<CommandResult>
    ) throws -> [RevisionRecord] {
        var nextRevisions = revisions
        let lifecycleTargets = try lifecycleTargets(of: command)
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

    public func referencesPurgedEvent(_ command: LedgerCommand) -> Bool {
        guard !execution.purgedEventIDs.isEmpty else { return false }
        let expected = command.identity.expectedRevisions.map(\.target)
        let affected = command.operations.flatMap(resolvableTargets)
        return (expected + affected).contains { target in
            guard case .event(let reference) = target else { return false }
            return execution.purgedEventIDs.contains(reference.id)
        }
    }

    private func resolvableTargets(of operation: LedgerCommandOperation) -> [LedgerEntityReference] {
        do { return try targets(of: operation) } catch { return [] }
    }

    public func commandTargets(_ command: LedgerCommand) throws -> [LedgerEntityReference] {
        try command.operations.flatMap { try targets(of: $0) }
    }

    // swiftlint:disable:next cyclomatic_complexity
    private func targets(of operation: LedgerCommandOperation) throws -> [LedgerEntityReference] {
        switch operation {
        case .reconciliation(let record): return try record.targets(in: spaceID)
        case .reviewedInvestmentTrade(let review):
            let position = LedgerEntityReference.assetPosition(
                .init(spaceID: spaceID, id: review.source.position.id))
            let event = LedgerEntityReference.event(.init(spaceID: spaceID, id: review.event.id))
            return [position, event]
        case .reviewedInvestmentReversal(let review):
            let position = LedgerEntityReference.assetPosition(
                .init(spaceID: spaceID, id: review.source.position.id))
            guard let trade = review.source.records.trades.first(where: { $0.id == review.trade }) else {
                throw DomainValidationError.investmentTradeUnavailable
            }
            return [position, .event(.init(spaceID: spaceID, id: trade.cashEvent.id))]
        case .reviewedInvestmentAction(let review):
            return [
                .assetPosition(.init(spaceID: spaceID, id: review.source.position.id)),
                .asset(.init(spaceID: spaceID, id: review.asset.asset.id)),
            ] + (review.event.map { [.event(.init(spaceID: spaceID, id: $0.id))] } ?? [])
        case .reviewedInvestmentActionReversal(let review): return actionReversalTargets(review)
        case .reviewedDebtSettlement(let review):
            let debt = LedgerEntityReference.debt(.init(spaceID: spaceID, id: review.source.debt.id))
            let event = LedgerEntityReference.event(.init(spaceID: spaceID, id: review.event.id))
            return [debt, event]
        case .reviewedDebtSettlementChange(let review):
            let debt = LedgerEntityReference.debt(.init(spaceID: spaceID, id: review.source.debt.id))
            guard let event = try review.cashEvent(in: self) else { return [debt] }
            return [debt, .event(.init(spaceID: spaceID, id: event.id))]
        case .reorderCategories(let ids):
            return ids.map { .category(.init(spaceID: spaceID, id: $0)) }
        case .reorderAccounts(let ids):
            return ids.map { .account(.init(spaceID: spaceID, id: $0)) }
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

    private func lifecycleTargets(of command: LedgerCommand) throws -> Set<LedgerEntityReference> {
        var targets = Set<LedgerEntityReference>()
        for operation in command.operations {
            switch operation {
            case .trashEvents(let ids):
                for id in ids { targets.insert(.event(.init(spaceID: spaceID, id: id))) }
            case .restore(let id):
                for prior in trash.first(where: { $0.group.id == id })?.priorEvents ?? [] {
                    targets.insert(.event(.init(spaceID: spaceID, id: prior.id)))
                }
            case .reviewedInvestmentReversal, .reviewedInvestmentActionReversal:
                if let id = reversedCash(operation) { targets.insert(.event(.init(spaceID: spaceID, id: id))) }
            case .reviewedDebtSettlementChange(let review):
                if let event = try review.cashEvent(in: self) {
                    targets.insert(.event(.init(spaceID: spaceID, id: event.id)))
                }
            default: break
            }
        }
        return targets
    }

}

extension LedgerBook {
    public func metadata(for target: LedgerEntityReference) -> RecordMetadata? {
        switch target {
        case .asset, .assetPosition, .debt, .noncashPosition, .capitalSnapshot: capitalMetadata(for: target)
        case .account(let ref): accounts.first { $0.id == ref.id }?.metadata
        case .unit(let ref): units.first { $0.id == ref.id }?.metadata
        case .opening(let ref): openings.first { $0.id == ref.id }?.metadata
        case .reconciliation(let ref): reconciliations.first { $0.id == ref.id }?.metadata
        case .event(let ref): events.first { $0.id == ref.id }?.metadata
        case .category, .tag, .place, .rule, .template, .counterparty: catalogMetadata(for: target)
        case .subscription, .repeatingPayment, .budget, .fundingTarget, .goal, .fundingAllocation, .fundingUse:
            planningMetadata(for: target)
        default: nil
        }
    }

    func metadataIndex() -> [LedgerEntityReference: RecordMetadata] {
        var index: [LedgerEntityReference: RecordMetadata] = [:]
        func add(_ reference: LedgerEntityReference, _ metadata: RecordMetadata) {
            if index[reference] == nil { index[reference] = metadata }
        }
        for (reference, metadata) in capitalMetadataEntries() { add(reference, metadata) }
        for value in accounts { add(.account(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in units { add(.unit(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in openings { add(.opening(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in reconciliations { add(.reconciliation(.init(spaceID: spaceID, id: value.id)), value.metadata) }
        for value in events { add(.event(.init(spaceID: spaceID, id: value.id)), value.metadata) }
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

}

extension LedgerEntityReference {
    func requireLedgerSpace(_ expected: SpaceID) throws {
        guard spaceID == expected else { throw DomainValidationError.scopeMismatch }
    }
}

extension LedgerBook {
    private func validateBatch(_ command: LedgerCommand, at instant: Date) throws {
        try requireSubscriptionReview(command, at: instant)
        if command.operations.count != 1,
            command.operations.contains(where: { if case .reconciliation = $0 { true } else { false } })
        {
            throw DomainValidationError.invalidValue("reconciliation command batch")
        }
        try requireSingleRemoval(command)
        try requireInvestmentOpeningAlone(command)
        try requireInvestmentTradeAlone(command)
        try requireInvestmentReversalAlone(command)
        try requireInvestmentActionReversalAlone(command)
        try requireInvestmentActionAlone(command)
        try requireDebtRepaymentAlone(command)
        try requireDebtSettlementChangeAlone(command)
        try requireReviewedFundingAlone(command)
    }

    private func requireSingleRemoval(_ command: LedgerCommand) throws {
        let removals = command.operations.filter { if case .trashEvents = $0 { true } else { false } }
        guard removals.count <= 1 else { throw DomainValidationError.invalidValue("multiple event removals") }
    }
}
