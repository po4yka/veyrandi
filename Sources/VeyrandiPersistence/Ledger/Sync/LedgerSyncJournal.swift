import Foundation
import VeyrandiApplication
import VeyrandiCore

enum LedgerSyncJournal {
    static func validateReceipts(
        _ incoming: [NativeSyncCommand], held: [NativeSyncCommand], in book: LedgerBook, orders: [UUID: UInt64]
    ) throws {
        let pending = incoming + held
        guard pending.allSatisfy({ $0.order <= NativeSyncCommand.maximumOrder }) else {
            throw NativeSyncError.damaged
        }
        let overlap = Set(pending.lazy.map(\.operationID).filter { orders[$0] != nil })
        let matching = try syncCommands(in: overlap, book: book, orders: orders)
        try NativeSyncPayloadWire.requireConsistentReceipts(local: matching, held: held, incoming: incoming)
    }

    static func syncCommands(in ids: Set<UUID>, book: LedgerBook, orders: [UUID: UInt64]) throws
        -> [NativeSyncCommand]
    {
        guard !ids.isEmpty else { return [] }
        return try book.execution.journalRows.compactMap {
            guard ids.contains($0.operationID) else { return nil }
            return try syncCommand($0, units: book.units, orders: orders)
        }
    }

    static func unresolved(_ ids: [UUID], in commands: [NativeSyncCommand]) -> [NativeSyncCommand] {
        let rejected = Set(ids)
        return unique(commands).filter { rejected.contains($0.operationID) }.sorted(by: NativeSyncCommand.precedes)
    }

    static func heldCommands(_ data: Data?) throws -> [NativeSyncCommand] {
        guard let data, !data.isEmpty else { return [] }
        return try JSONDecoder().decode([NativeSyncCommand].self, from: data)
    }

    static func syncCommands(_ book: LedgerBook, orders stored: Data?) throws -> [NativeSyncCommand] {
        let known = try orders(stored, journal: book.execution.journalRows)
        return try book.execution.journalRows.map { try syncCommand($0, units: book.units, orders: known) }
    }

    static func syncCommand(_ record: LedgerCommandRecord, units: [AccountUnit], orders: [UUID: UInt64]) throws
        -> NativeSyncCommand
    {
        let identity = record.command.identity.operationID
        guard let order = orders[identity] else { throw LedgerPersistenceError.invalidArchive }
        return .init(
            operationID: identity, order: order, committedAt: record.result.metadata.createdAt,
            payload: try NativeSyncPayloadWire.encode(record.command, units: units))
    }

    static func orders(_ stored: Data?, journal: LedgerPages<LedgerCommandRecord>) throws -> [UUID: UInt64] {
        var known: [String: UInt64] = [:]
        if let stored, !stored.isEmpty {
            let decoded: [String: UInt64]
            do {
                decoded = try JSONDecoder().decode([String: UInt64].self, from: stored)
            } catch {
                throw LedgerPersistenceError.invalidArchive
            }
            guard decoded.values.allSatisfy({ $0 <= NativeSyncCommand.maximumOrder }) else {
                throw LedgerPersistenceError.invalidArchive
            }
            known = decoded
        }
        var orders: [UUID: UInt64] = [:]
        var newest: UInt64 = 0
        for record in journal {
            let identity = record.command.identity.operationID
            guard newest < NativeSyncCommand.maximumOrder else { throw LedgerPersistenceError.invalidArchive }
            let order = known[identity.uuidString] ?? newest + 1
            orders[identity] = order
            newest = max(newest, order)
        }
        return orders
    }

    static func encode(_ orders: [UUID: UInt64]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(Dictionary(uniqueKeysWithValues: orders.map { ($0.key.uuidString, $0.value) }))
    }

    static func events(of record: LedgerCommandRecord) -> Set<UUID> {
        guard case .committed(let references) = record.result.outcome else { return [] }
        return Set(
            references.compactMap { reference in
                if case .event(let event) = reference { return event.id.rawValue }
                return nil
            })
    }

    static func unique(_ commands: [NativeSyncCommand]) -> [NativeSyncCommand] {
        var seen: Set<UUID> = []
        return commands.filter { seen.insert($0.operationID).inserted }
    }

    static func apply(
        _ commands: [NativeSyncCommand], to start: LedgerBook, after newest: UInt64
    ) throws -> (book: LedgerBook, rejected: [UUID]) {
        var replay = LedgerCommandReplay(book: start, newest: newest)
        for command in commands { replay.append(command) }
        replay.flush()
        return (replay.book, replay.rejected)
    }

    static func replay(orders: [UUID: UInt64], adding incoming: [NativeSyncCommand], current: LedgerBook)
        throws -> (book: LedgerBook, rejected: [UUID])
    {
        var local = try current.execution.journalRows.map { record in
            guard let order = orders[record.operationID] else { throw LedgerPersistenceError.invalidArchive }
            return LedgerReplayEntry.local(record, order: order)
        }
        let ordered = !zip(local, local.dropFirst()).contains(where: { $1.position < $0.position })
        if !ordered {
            local.sort { $0.position < $1.position }
        }
        let added = unique(incoming).map(LedgerReplayEntry.remote)
        guard let first = added.map(\.position).min() else { return (current, []) }
        let common = local.firstIndex { first < $0.position } ?? local.endIndex
        let suffix = (local[common...] + added).sorted { $0.position < $1.position }
        var prefix = try verifiedPrefix(of: current, local: local, count: common, ordered: ordered)
        for entry in suffix { prefix.append(entry) }
        prefix.flush()
        return (prefix.book, prefix.rejected)
    }

    private static func verifiedPrefix(
        of current: LedgerBook, local: [LedgerReplayEntry], count: Int, ordered: Bool
    ) throws -> LedgerCommandReplay {
        let units = Dictionary(uniqueKeysWithValues: current.units.map { ($0.id.rawValue, $0) })
        var prefix = LedgerCommandReplay(book: try LedgerBook(spaceID: current.spaceID), newest: 0, localUnits: units)
        let start =
            ordered
            ? current.execution.journalRows.lastIndex { $0.command.independentExpense == nil }.map { $0 + 1 } ?? 0
            : count
        let boundary = min(start, count)
        for entry in local[..<boundary] { prefix.append(entry) }
        prefix.flush()
        guard prefix.rejected.isEmpty else { throw NativeSyncError.notRebuildable }
        if boundary < count {
            let reachable = (boundary..<local.count).allSatisfy { index in
                let prior = index == 0 ? 0 : local[index - 1].position.order
                return LedgerCommandReplay.accepts(order: local[index].position.order, after: prior)
            }
            if reachable, let book = current.expenseReplayCheckpoint(after: prefix.book, retaining: count) {
                return LedgerCommandReplay(book: book, newest: local[count - 1].position.order, localUnits: units)
            }
        }
        for entry in local[boundary..<count] { prefix.append(entry) }
        prefix.flush()
        guard prefix.rejected.isEmpty else { throw NativeSyncError.notRebuildable }
        var prior = prefix
        for entry in local[count...] { prior.append(entry) }
        prior.flush()
        guard sameRecords(prior.book, current) else { throw NativeSyncError.notRebuildable }
        return prefix
    }

    static func rebuild(
        _ commands: [NativeSyncCommand], spaceID: SpaceID
    ) throws -> (book: LedgerBook, rejected: [UUID]) {
        try apply(
            unique(commands).sorted(by: NativeSyncCommand.precedes), to: LedgerBook(spaceID: spaceID), after: 0)
    }

    static func sameRecords(_ lhs: LedgerBook, _ rhs: LedgerBook) -> Bool {
        lhs.accounts == rhs.accounts && lhs.units == rhs.units && lhs.openings == rhs.openings
            && lhs.eventRows == rhs.eventRows && lhs.reconciliations == rhs.reconciliations
            && lhs.catalog == rhs.catalog && lhs.planning == rhs.planning
            && lhs.capital == rhs.capital && lhs.trash == rhs.trash
            && lhs.execution.revisionRows == rhs.execution.revisionRows
            && lhs.execution.purgedEventIDs == rhs.execution.purgedEventIDs
            && lhs.execution.purgedOperationIDs == rhs.execution.purgedOperationIDs
            && lhs.execution.importedReceipts == rhs.execution.importedReceipts
    }
}
