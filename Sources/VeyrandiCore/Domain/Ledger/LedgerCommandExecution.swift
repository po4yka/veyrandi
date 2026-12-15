public import Foundation

extension LedgerBook {
    public func applying(_ command: LedgerCommand, at instant: Date) throws -> LedgerCommandApplication {
        try applying(command, at: instant, validateCompleteBook: false)
    }

    func applying(_ command: LedgerCommand, at instant: Date, validateCompleteBook: Bool) throws
        -> LedgerCommandApplication
    {
        guard !execution.purgedOperationIDs.contains(command.identity.operationID) else {
            throw DomainValidationError.conflict
        }
        if let prior = receipt(for: command.identity.operationID) {
            guard prior.command == command else { throw DomainValidationError.conflict }
            return LedgerCommandApplication(book: self, result: prior.result, replayed: true)
        }
        if !validateCompleteBook, let added = try applyingLocalExpense(command, at: instant) { return added }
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
        let resultID = EntityID<CommandReceipt>(command.identity.operationID)
        let resultReference = ScopedReference<CommandReceipt>(spaceID: spaceID, id: resultID)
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
            catalog: next.catalog, planning: next.planning, capital: next.capital,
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
        resultReference: ScopedReference<CommandReceipt>
    ) throws -> [RevisionRecord] {
        var nextRevisions = revisions
        let lifecycleTargets = try lifecycleTargets(of: command)
        let owners = next.ownerMetadata()
        for target in targets {
            guard let updated = next.metadata(for: target, owners: owners) else {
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
        case .reconciliation(let record): return try targets(of: record)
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
            guard let event = try cashEvent(for: review) else { return [debt] }
            return [debt, .event(.init(spaceID: spaceID, id: event.id))]
        case .reorderCategories(let ids):
            return ids.map { .category(.init(spaceID: spaceID, id: $0)) }
        case .reorderAccounts(let ids):
            return ids.map { .account(.init(spaceID: spaceID, id: $0)) }
        case .trashEvents(let ids, let snapshots):
            return try removalTargets(ids, snapshots: snapshots)
        case .restore(let id):
            guard let entry = trash.first(where: { $0.group.id == id }) else {
                throw DomainValidationError.missingReference("trash group")
            }
            return entry.priorEvents.map { .event(.init(spaceID: spaceID, id: $0.id)) }
                + entry.snapshots.map(LedgerEntityReference.snapshot)
        default:
            guard let reference = operation.directTarget else {
                throw DomainValidationError.invalidValue("missing command target")
            }
            try reference.requireLedgerSpace(spaceID)
            return [reference]
        }
    }

    private func removalTargets(
        _ ids: Set<EntityID<LedgerEvent>>, snapshots: Set<EntityID<CapitalSnapshot>>
    ) throws -> [LedgerEntityReference] {
        guard !ids.isEmpty || !snapshots.isEmpty else {
            throw DomainValidationError.invalidValue("empty event removal")
        }
        let events = ids.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }.map {
            LedgerEntityReference.event(.init(spaceID: spaceID, id: $0))
        }
        return events
            + snapshots.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }.map {
                .capitalSnapshot(.init(spaceID: spaceID, id: $0))
            }
    }

    private func lifecycleTargets(of command: LedgerCommand) throws -> Set<LedgerEntityReference> {
        var targets = Set<LedgerEntityReference>()
        for operation in command.operations {
            switch operation {
            case .trashEvents, .restore:
                targets.formUnion(try self.targets(of: operation))
            case .reviewedInvestmentReversal, .reviewedInvestmentActionReversal:
                if let id = reversedCash(operation) { targets.insert(.event(.init(spaceID: spaceID, id: id))) }
            case .reviewedDebtSettlementChange(let review):
                if let event = try cashEvent(for: review) {
                    targets.insert(.event(.init(spaceID: spaceID, id: event.id)))
                }
            default: break
            }
        }
        return targets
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
