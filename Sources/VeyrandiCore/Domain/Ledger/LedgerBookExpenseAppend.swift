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
            !execution.importedReceipts.contains(where: {
                $0.destinationResult.id.rawValue == command.identity.operationID
            }),
            !events.contains(where: { prior in
                prior.id == event.id || prior.components.contains { $0.id == event.components[0].id }
                    || prior.movements.contains { $0.id == event.movements[0].id }
            })
        else { return nil }
        let basis = try LedgerBook(spaceID: spaceID, accounts: accounts, units: units)
        let one = try basis.applying(command, at: instant, validateCompleteBook: true)
        guard let accepted = one.book.events.first else { throw DomainValidationError.missingReference("expense") }
        var bounds = amountBounds
        try bounds.add(accepted)
        let book = try LedgerBook(prior: self, appending: one.book, bounds: bounds)
        return .init(book: book, result: one.result, replayed: false)
    }

    private init(prior: LedgerBook, appending one: LedgerBook, bounds: LedgerAmountBounds) throws {
        spaceID = prior.spaceID
        generation = try prior.generation.advanced()
        accounts = prior.accounts
        units = prior.units
        openings = prior.openings
        events = prior.events + one.events
        reconciliations = prior.reconciliations
        catalog = prior.catalog
        planning = prior.planning
        capital = prior.capital
        execution = .init(
            journal: prior.journal + one.journal, trash: prior.trash, revisions: prior.revisions + one.revisions,
            importedReceipts: prior.execution.importedReceipts, purgedEventIDs: prior.execution.purgedEventIDs,
            purgedOperationIDs: prior.execution.purgedOperationIDs)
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
            (try? prefix(removing: added)) == base
        else { return nil }
        let working = LedgerCommandWorkingRead(book: base)
        for offset in 0..<added {
            let record = journal[start + offset]
            let saved = events[base.events.count + offset]
            let revision = revisions[base.revisions.count + offset]
            guard record.matchesExpenseCreation(saved, revision: revision, in: working) else { return nil }
        }
        return try? prefix(removing: journal.count - receiptCount)
    }

    private func prefix(removing count: Int) throws -> Self {
        try Self(
            spaceID: spaceID, generation: .init(generation.rawValue - UInt64(count)), accounts: accounts, units: units,
            openings: openings, events: Array(events.dropLast(count)), reconciliations: reconciliations,
            catalog: catalog,
            planning: planning, capital: capital,
            execution: .init(
                journal: Array(journal.dropLast(count)), trash: trash, revisions: Array(revisions.dropLast(count)),
                importedReceipts: execution.importedReceipts, purgedEventIDs: execution.purgedEventIDs,
                purgedOperationIDs: execution.purgedOperationIDs))
    }
}

extension LedgerCommandRecord {
    fileprivate func matchesExpenseCreation(
        _ saved: LedgerEvent, revision: RevisionRecord, in working: LedgerCommandWorkingRead
    ) -> Bool {
        let stamp = result.metadata
        guard let submitted = command.independentExpense,
            (try? working.rebasedEvent(submitted, previous: nil, at: stamp.createdAt)) == saved
        else { return false }
        let target = LedgerEntityReference.event(.init(spaceID: saved.metadata.spaceID, id: saved.id))
        return stamp.state == .active && stamp.revision == .initial && stamp.updatedAt == stamp.createdAt
            && result.outcome == .committed([target]) && revision.target == target
            && revision.command.id == result.id && revision.authorDeviceID == command.authorDeviceID
            && revision.revision == .initial && revision.detailedChange == nil
    }
}
