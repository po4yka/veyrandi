import Foundation

extension LedgerCommand {
    public var independentExpense: LedgerEvent? {
        guard identity.expectedRevisions.isEmpty, operations.count == 1,
            case .event(let event) = operations[0], event.metadata.state == .active,
            event.bankImportRow == nil, event.components.count == 1, event.components[0].purpose == .expense,
            event.components[0].counterparty == nil, event.movements.count == 1,
            event.components[0].amount.currency == event.movements[0].amount.currency,
            event.content.classifications.isEmpty, event.content.tagLinks.isEmpty
        else { return nil }
        let annotations = event.content.annotations
        guard annotations.transferTopology == .local, annotations.conversionRates.isEmpty,
            annotations.refundLinks.isEmpty,
            annotations.place == nil, annotations.settles == nil
        else { return nil }
        return event
    }
}

extension LedgerBook {
    func appendingPlainExpense(_ command: LedgerCommand, at instant: Date) throws -> LedgerCommandApplication? {
        guard !events.isEmpty, let event = command.independentExpense, capital == .init(), planning == .init(),
            !execution.purgedEventIDs.contains(event.id),
            index.canAppend(event, operationID: command.identity.operationID)
        else { return nil }
        let basis = try LedgerBook(spaceID: spaceID, accounts: accounts, units: units)
        let one = try basis.applying(command, at: instant, validateCompleteBook: true)
        guard let accepted = one.book.events.first else { throw DomainValidationError.missingReference("expense") }
        var bounds = amountBounds
        try bounds.add(accepted)
        let book = try LedgerBook(
            copying: self, generation: generation.advanced(), events: events + one.book.events,
            history: (journal + one.book.journal, revisions + one.book.revisions), bounds: bounds)
        return .init(book: book, result: one.result, replayed: false)
    }

    private init(
        copying prior: LedgerBook, generation: Revision, events: [LedgerEvent],
        history: (journal: [LedgerCommandRecord], revisions: [RevisionRecord]), bounds: LedgerAmountBounds
    ) {
        spaceID = prior.spaceID
        self.generation = generation
        accounts = prior.accounts
        units = prior.units
        openings = prior.openings
        self.events = events
        reconciliations = prior.reconciliations
        catalog = prior.catalog
        planning = prior.planning
        capital = prior.capital
        execution = .init(
            journal: history.journal, trash: prior.trash, revisions: history.revisions,
            importedReceipts: prior.execution.importedReceipts, purgedEventIDs: prior.execution.purgedEventIDs,
            purgedOperationIDs: prior.execution.purgedOperationIDs)
        if events.count == prior.events.count + 1, let event = events.last, let record = history.journal.last {
            var updated = prior.index
            updated.index(event, at: prior.events.count)
            updated.receipts[record.command.identity.operationID] = prior.journal.count
            index = updated
        } else {
            index = Self.makeIndex(events: events, execution: execution)
        }
        amountBounds = bounds
    }
}

extension LedgerBook {
    public func expenseReplayCheckpoint(
        after base: LedgerBook, retaining receiptCount: Int
    ) -> LedgerBook? {
        let start = base.journal.count
        let added = journal.count - start
        guard start < receiptCount, receiptCount <= journal.count,
            added == events.count - base.events.count, added == revisions.count - base.revisions.count,
            generation.rawValue == UInt64(journal.count), capital == .init(), planning == .init(),
            prefix(removing: added, bounds: base.amountBounds) == base
        else { return nil }
        let working = LedgerCommandWorkingRead(book: base)
        var bounds = base.amountBounds
        for offset in 0..<added {
            let record = journal[start + offset]
            let saved = events[base.events.count + offset]
            let revision = revisions[base.revisions.count + offset]
            guard record.matchesExpenseCreation(saved, revision: revision, in: working) else { return nil }
            if start + offset < receiptCount {
                do { try bounds.add(saved) } catch { return nil }
            }
        }
        return prefix(removing: journal.count - receiptCount, bounds: bounds)
    }

    private func prefix(removing count: Int, bounds: LedgerAmountBounds) -> Self {
        Self(
            copying: self, generation: .init(generation.rawValue - UInt64(count)),
            events: Array(events.dropLast(count)),
            history: (Array(journal.dropLast(count)), Array(revisions.dropLast(count))), bounds: bounds)
    }
}

extension LedgerCommandRecord {
    fileprivate func matchesExpenseCreation(
        _ saved: LedgerEvent, revision: RevisionRecord, in working: LedgerCommandWorkingRead
    ) -> Bool {
        let stamp = result.metadata
        guard let submitted = command.independentExpense else { return false }
        let matches =
            submitted == saved
            && working.preservesOnCreation(saved.metadata, at: stamp.createdAt)
            && working.preservesOnCreation(saved.components[0].metadata, at: stamp.createdAt)
            && working.preservesOnCreation(saved.movements[0].metadata, at: stamp.createdAt)
        guard matches || working.rebasesToSaved(submitted, saved, at: stamp.createdAt) else { return false }
        let target = LedgerEntityReference.event(.init(spaceID: saved.metadata.spaceID, id: saved.id))
        return stamp.state == .active && stamp.revision == .initial && stamp.updatedAt == stamp.createdAt
            && result.outcome == .committed([target]) && revision.target == target
            && revision.command.id == result.id && revision.authorDeviceID == command.authorDeviceID
            && revision.revision == .initial && revision.detailedChange == nil
    }
}

extension LedgerCommandWorkingRead {
    fileprivate func preservesOnCreation(_ metadata: RecordMetadata, at instant: Date) -> Bool {
        do { return try rebasedMetadata(metadata, previous: nil, at: instant) == metadata } catch { return false }
    }

    fileprivate func rebasesToSaved(_ submitted: LedgerEvent, _ saved: LedgerEvent, at instant: Date) -> Bool {
        do { return try rebasedEvent(submitted, previous: nil, at: instant) == saved } catch { return false }
    }
}
