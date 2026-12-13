import Foundation
import VeyrandiApplication
import VeyrandiCore

extension LedgerCommandRecord {
    var operationID: UUID { command.identity.operationID }
}

enum LedgerReplayEntry {
    case local(LedgerCommandRecord, order: UInt64)
    case remote(NativeSyncCommand)

    var position: NativeSyncCommand.Position {
        switch self {
        case .local(let record, let order):
            .init(order: order, committedAt: record.result.metadata.createdAt, operationID: record.operationID)
        case .remote(let wire): wire.position
        }
    }
}

struct LedgerCommandReplay {
    private struct Entry {
        let order: UInt64
        let time: Date
        let command: LedgerCommand
    }

    private(set) var book: LedgerBook
    private(set) var rejected: [UUID] = []
    private let localUnits: [UUID: AccountUnit]
    private var newest: UInt64
    private var expenses: [Entry] = []

    init(book: LedgerBook, newest: UInt64, localUnits: [UUID: AccountUnit] = [:]) {
        self.localUnits = localUnits
        self.book = book
        self.newest = newest
    }

    mutating func append(_ wire: NativeSyncCommand) {
        append(.remote(wire))
    }

    mutating func append(_ input: LedgerReplayEntry) {
        let command: LedgerCommand
        do {
            switch input {
            case .local(let record, _):
                command = try NativeSyncPayloadWire.resolve(
                    LedgerWireCommand(record.command), fallback: localUnits, known: book.units)
            case .remote(let wire):
                command = try NativeSyncPayloadWire.decode(wire.payload, known: book.units)
            }
            guard command.identity.operationID == input.position.operationID else { throw NativeSyncError.damaged }
        } catch {
            flush()
            rejected.append(input.position.operationID)
            return
        }
        let entry = Entry(order: input.position.order, time: input.position.committedAt, command: command)
        if command.independentExpense != nil {
            expenses.append(entry)
        } else {
            flush()
            apply(entry)
        }
    }

    mutating func flush() {
        guard !expenses.isEmpty else { return }
        if expenses.count > 1, expenses.count > 8 || expenses.count >= book.eventRows.count,
            book.capital == .init(), book.planning == .init(),
            let result = batchedExpenses()
        {
            book = result.book
            newest = result.order
        } else {
            for entry in expenses { apply(entry) }
        }
        expenses.removeAll(keepingCapacity: true)
    }

    private func batchedExpenses() -> (book: LedgerBook, order: UInt64)? {
        do {
            return try applyingExpenses()
        } catch {
            return nil
        }
    }

    private mutating func apply(_ entry: Entry) {
        do {
            guard Self.accepts(order: entry.order, after: newest) else { throw NativeSyncError.damaged }
            book = try book.applying(entry.command, at: entry.time).book
            newest = max(newest, entry.order)
        } catch { rejected.append(entry.command.identity.operationID) }
    }

    static func accepts(order: UInt64, after newest: UInt64) -> Bool {
        order <= NativeSyncCommand.maximumOrder && order <= newest + NativeSyncCommand.maximumOrderGap
    }

    private func applyingExpenses() throws -> (book: LedgerBook, order: UInt64)? {
        let accounts = try LedgerBook(spaceID: book.spaceID, accounts: book.accounts, units: book.units)
        var order = newest
        var generation = book.generation
        var events = book.events
        var journal = book.journal
        var revisions = book.revisions
        for entry in expenses {
            guard Self.accepts(order: entry.order, after: order) else { throw NativeSyncError.damaged }
            let one = try accounts.applying(entry.command, at: entry.time).book
            events.append(contentsOf: one.events)
            journal.append(contentsOf: one.journal)
            revisions.append(contentsOf: one.revisions)
            order = max(order, entry.order)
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
        guard ledger.canBatchExpenseAmounts else { return nil }
        return (ledger, order)
    }
}
