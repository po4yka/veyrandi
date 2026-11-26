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
