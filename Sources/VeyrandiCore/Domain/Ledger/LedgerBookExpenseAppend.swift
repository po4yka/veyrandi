import Foundation

extension LedgerCommand {
    public var independentExpense: LedgerEvent? {
        guard identity.expectedRevisions.isEmpty, operations.count == 1,
            case .event(let event) = operations[0], event.isLocalExpense,
            event.components[0].counterparty == nil, event.content.classifications.isEmpty,
            event.content.tagLinks.isEmpty, event.content.annotations.place == nil
        else { return nil }
        return event
    }
}

extension LedgerBook {
    func applyingLocalExpense(_ command: LedgerCommand, at instant: Date) throws -> LedgerCommandApplication? {
        guard !eventRows.isEmpty, command.operations.count == 1, case .event(let proposed) = command.operations[0],
            proposed.isLocalExpense, !expenseLinks.includes(proposed),
            !execution.purgedEventIDs.contains(proposed.id), !index.imported.contains(command.identity.operationID)
        else { return nil }
        let previous = event(id: proposed.id)
        guard mayIsolate(proposed, replacing: previous) else { return nil }
        let basis = try LedgerBook(
            spaceID: spaceID, accounts: accounts, units: units, events: previous.map { [$0] } ?? [], catalog: catalog)
        let one = try basis.applying(command, at: instant, validateCompleteBook: true)
        guard let saved = one.book.events.first, let receipt = one.book.journal.first,
            let revision = one.book.revisions.first
        else { throw DomainValidationError.missingReference("expense") }
        var bounds = amounts
        if let previous {
            guard bounds.canIsolateAmounts(of: previous) else { return nil }
            try bounds.remove(previous)
        }
        do { try bounds.add(saved) } catch { return nil }
        guard bounds.canIsolateAmounts(of: saved) else { return nil }
        let position = index.events[saved.id] ?? eventRows.count
        var updated = index
        updated.receipts[command.identity.operationID] = execution.journalRows.count
        updated.record(saved, prior: eventRows, position: position)
        let book = try LedgerBook(
            copying: self, generation: generation.advanced(),
            rows: LedgerPages(eventRows, writing: saved, at: position),
            execution: .init(execution, adding: receipt, revision: revision), index: updated, bounds: bounds)
        return .init(book: book, result: one.result, replayed: false)
    }

    private func mayIsolate(_ event: LedgerEvent, replacing previous: LedgerEvent?) -> Bool {
        let component = event.components[0].id
        let movement = event.movements[0].id
        let priorSplits = Set(previous?.content.classifications.map(\.id) ?? [])
        guard event.content.classifications.allSatisfy({ priorSplits.contains($0.id) || index.splits[$0.id] == nil })
        else { return false }
        guard let previous else { return index.components[component] == nil && index.movements[movement] == nil }
        return previous.isLocalExpense && previous.components[0].id == component
            && previous.movements[0].id == movement && index.refunds[component] == nil
            && index.settlements[previous.id] == nil
    }

    private init(
        copying prior: LedgerBook, generation: Revision, rows: LedgerPages<LedgerEvent>,
        execution: LedgerExecutionState, index: LedgerBookIndex, bounds: LedgerMonetaryIndex
    ) {
        spaceID = prior.spaceID
        self.generation = generation
        accounts = prior.accounts
        units = prior.units
        openings = prior.openings
        eventRows = rows
        reconciliations = prior.reconciliations
        catalog = prior.catalog
        planning = prior.planning
        capital = prior.capital
        self.execution = execution
        self.index = index
        expenseLinks = prior.expenseLinks
        owners = prior.owners
        amounts = bounds
    }
}

extension LedgerBook {
    package var canBatchExpenseAmounts: Bool { amounts.canBatchExpenseAmounts }

    public func expenseReplayCheckpoint(
        after base: LedgerBook, retaining receiptCount: Int
    ) -> LedgerBook? {
        let start = base.execution.journalRows.count
        let added = execution.journalRows.count - start
        guard start < receiptCount, receiptCount <= execution.journalRows.count,
            added == eventRows.count - base.eventRows.count,
            added == execution.revisionRows.count - base.execution.revisionRows.count,
            generation.rawValue == UInt64(execution.journalRows.count), capital == .init(), planning == .init(),
            prefix(removing: added, bounds: base.amounts) == base
        else { return nil }
        guard canBatchExpenseAmounts else { return serialCheckpoint(after: base, retaining: receiptCount) }
        let rules = LedgerRevisionRules(spaceID: base.spaceID, units: base.units, agentCommand: false)
        var bounds = base.amounts
        for offset in 0..<added {
            let record = execution.journalRows[start + offset]
            let saved = eventRows[base.eventRows.count + offset]
            let revision = execution.revisionRows[base.execution.revisionRows.count + offset]
            guard rules.matchesExpenseCreation(record, saved: saved, revision: revision) else { return nil }
            if start + offset < receiptCount {
                do { try bounds.add(saved) } catch { return nil }
            }
        }
        return prefix(removing: execution.journalRows.count - receiptCount, bounds: bounds)
    }

    private func serialCheckpoint(after base: Self, retaining receiptCount: Int) -> Self? {
        var replay = base
        var checkpoint: Self?
        for record in execution.journalRows.dropFirst(base.execution.journalRows.count) {
            guard record.command.independentExpense != nil else { return nil }
            do {
                replay = try replay.applying(record.command, at: record.result.metadata.createdAt).book
            } catch { return nil }
            if replay.execution.journalRows.count == receiptCount { checkpoint = replay }
        }
        return replay == self ? checkpoint : nil
    }

    private func prefix(removing count: Int, bounds: LedgerMonetaryIndex) -> Self {
        let retained = Array(eventRows.dropLast(count))
        let history = LedgerExecutionState(
            journal: Array(execution.journalRows.dropLast(count)), trash: trash,
            revisions: Array(execution.revisionRows.dropLast(count)),
            importedReceipts: execution.importedReceipts, purgedEventIDs: execution.purgedEventIDs,
            purgedOperationIDs: execution.purgedOperationIDs)
        return Self(
            copying: self, generation: .init(generation.rawValue - UInt64(count)),
            rows: LedgerPages(retained), execution: history,
            index: Self.makeIndex(events: retained, execution: history),
            bounds: bounds)
    }
}

extension LedgerRevisionRules {
    fileprivate func matchesExpenseCreation(
        _ record: LedgerCommandRecord, saved: LedgerEvent, revision: RevisionRecord
    ) -> Bool {
        let result = record.result
        let command = record.command
        let stamp = result.metadata
        guard let submitted = command.independentExpense else { return false }
        let matches =
            submitted == saved
            && preservesOnCreation(saved.metadata, at: stamp.createdAt)
            && preservesOnCreation(saved.components[0].metadata, at: stamp.createdAt)
            && preservesOnCreation(saved.movements[0].metadata, at: stamp.createdAt)
        guard matches || rebasesToSaved(submitted, saved, at: stamp.createdAt) else { return false }
        let target = LedgerEntityReference.event(.init(spaceID: saved.metadata.spaceID, id: saved.id))
        return stamp.state == .active && stamp.revision == .initial && stamp.updatedAt == stamp.createdAt
            && result.outcome == .committed([target]) && revision.target == target
            && revision.command.id == result.id && revision.authorDeviceID == command.authorDeviceID
            && revision.revision == .initial && revision.detailedChange == nil
    }
}

extension LedgerRevisionRules {
    fileprivate func preservesOnCreation(_ metadata: RecordMetadata, at instant: Date) -> Bool {
        do { return try rebasedMetadata(metadata, previous: nil, at: instant) == metadata } catch { return false }
    }

    fileprivate func rebasesToSaved(_ submitted: LedgerEvent, _ saved: LedgerEvent, at instant: Date) -> Bool {
        do { return try rebasedEvent(submitted, previous: nil, at: instant) == saved } catch { return false }
    }
}
