import Foundation
import VeyrandiApplication
import VeyrandiCore

struct LedgerCommandReplay {
    private struct Entry {
        let wire: NativeSyncCommand
        let command: LedgerCommand
    }

    private(set) var book: LedgerBook
    private(set) var rejected: [UUID] = []
    private var newest: UInt64
    private var expenses: [Entry] = []

    init(book: LedgerBook, newest: UInt64) {
        self.book = book
        self.newest = newest
    }

    mutating func append(_ wire: NativeSyncCommand) {
        guard let command = try? NativeSyncPayloadWire.decode(wire.payload, known: book.units),
            command.identity.operationID == wire.operationID
        else {
            flush()
            rejected.append(wire.operationID)
            return
        }
        let entry = Entry(wire: wire, command: command)
        if command.independentExpense != nil {
            expenses.append(entry)
        } else {
            flush()
            apply(entry)
        }
    }

    mutating func flush() {
        guard !expenses.isEmpty else { return }
        if expenses.count > 1, book.capital == .init(), book.planning == .init(),
            let result = try? applyingExpenses()
        {
            book = result.book
            newest = result.order
        } else {
            for entry in expenses { apply(entry) }
        }
        expenses.removeAll(keepingCapacity: true)
    }

    private mutating func apply(_ entry: Entry) {
        do {
            try Self.requireOrder(entry.wire.order, after: newest)
            book = try book.applying(entry.command, at: entry.wire.committedAt).book
            newest = max(newest, entry.wire.order)
        } catch { rejected.append(entry.wire.operationID) }
    }

    private static func requireOrder(_ order: UInt64, after newest: UInt64) throws {
        guard order <= NativeSyncCommand.maximumOrder, order <= newest + NativeSyncCommand.maximumOrderGap
        else { throw NativeSyncError.damaged }
    }

    private func applyingExpenses() throws -> (book: LedgerBook, order: UInt64) {
        let accounts = try LedgerBook(spaceID: book.spaceID, accounts: book.accounts, units: book.units)
        var order = newest
        var generation = book.generation
        var events = book.events
        var journal = book.journal
        var revisions = book.revisions
        for entry in expenses {
            try Self.requireOrder(entry.wire.order, after: order)
            let one = try accounts.applying(entry.command, at: entry.wire.committedAt).book
            events.append(contentsOf: one.events)
            journal.append(contentsOf: one.journal)
            revisions.append(contentsOf: one.revisions)
            order = max(order, entry.wire.order)
            generation = try generation.advanced()
        }
        let ledger = try LedgerBook(
            spaceID: book.spaceID, generation: generation, accounts: book.accounts, units: book.units,
            openings: book.openings, events: events, reconciliations: book.reconciliations, catalog: book.catalog,
            planning: book.planning, capital: book.capital,
            execution: .init(
                journal: journal, trash: book.trash, revisions: revisions,
                importedReceipts: book.execution.importedReceipts,
                purgedEventIDs: book.execution.purgedEventIDs, purgedOperationIDs: book.execution.purgedOperationIDs))
        return (ledger, order)
    }
}
