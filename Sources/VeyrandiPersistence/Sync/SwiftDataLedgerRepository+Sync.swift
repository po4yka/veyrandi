public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLedgerRepository: NativeSyncLedger {
    public func syncCommands(spaceID: SpaceID) async throws -> [(command: NativeSyncCommand, events: Set<UUID>)] {
        let (book, commands) = try orderedJournal(spaceID: spaceID)
        return zip(commands, book.journal).map { ($0, Self.events(of: $1)) }
    }

    /// The book and its journal as sync commands, in the fixed order, from one read of the store.
    nonisolated private func orderedJournal(spaceID: SpaceID) throws -> (LedgerBook, [NativeSyncCommand]) {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let current = try load(makeContext())
            return (current.book, try Self.syncCommands(current.book, orders: current.record?.orders))
        }
    }

    public func journalEvents(spaceID: SpaceID) async throws -> [(operationID: UUID, events: Set<UUID>)] {
        try await read(spaceID: spaceID).ledger.journal.map { ($0.command.identity.operationID, Self.events(of: $0)) }
    }

    public func merge(
        _ incoming: [NativeSyncCommand], held: [NativeSyncCommand], spaceID: SpaceID
    ) async throws -> NativeSyncMerge {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try gate.criticalSection.withLock { _ in try mergeLocked(incoming, held: held) }
    }

    /// Throws when the book holds records that its command history cannot rebuild, such as a restored archive
    /// without its full history. Sync rebuilds books, so such a book cannot sync without data loss.
    public func requireRebuildable(spaceID: SpaceID) async throws {
        let (book, commands) = try orderedJournal(spaceID: spaceID)
        let rebuilt = try Self.rebuild(commands, spaceID: spaceID).book
        guard Self.sameRecords(rebuilt, book) else { throw NativeSyncError.notRebuildable }
    }

    public func versions(of command: NativeSyncCommand, spaceID: SpaceID) async throws -> NativeSyncConflictVersions {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        let current = try await read(spaceID: spaceID).ledger
        let rebased = try current.rebased(try NativeSyncPayloadWire.decode(command.payload, known: current.units))
        let applied = try current.applying(rebased, at: command.committedAt).book
        let before = Dictionary(uniqueKeysWithValues: current.events.map { ($0.id, $0) })
        let after = Dictionary(uniqueKeysWithValues: applied.events.map { ($0.id, $0) })
        // The content decides; a new revision alone is no difference that a person can choose between.
        let changed = Set(before.keys).union(after.keys).filter { id in
            before[id]?.content != after[id]?.content || before[id]?.dates != after[id]?.dates
        }
        return .init(
            records: changed.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }.map {
                .init(current: before[$0], rejected: after[$0])
            })
    }

    public func reapply(_ command: NativeSyncCommand, spaceID: SpaceID, at instant: Date) async throws {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        let read = try await read(spaceID: spaceID)
        let decoded = try NativeSyncPayloadWire.decode(command.payload, known: read.ledger.units)
        let rebased = try read.ledger.rebased(decoded)
        _ = try await commit(rebased, expectedBasis: read.basis, at: instant)
    }

    nonisolated private func mergeLocked(
        _ incoming: [NativeSyncCommand], held: [NativeSyncCommand]
    ) throws -> NativeSyncMerge {
        try gate.requireActive(spaceID: spaceID)
        guard allowsWrites, storageAllowsSave else { throw LedgerPersistenceError.readOnly }
        let context = makeContext()
        let current = try load(context)
        let local = try Self.syncCommands(current.book, orders: current.record?.orders)
        let known = Set(local.map(\.operationID))
        guard (incoming + held).allSatisfy({ $0.order <= NativeSyncCommand.maximumOrder }) else {
            throw NativeSyncError.damaged
        }
        let fresh = Self.unique(incoming.filter { !known.contains($0.operationID) }).sorted(
            by: NativeSyncCommand.precedes)
        guard !fresh.isEmpty else { return .init(rejected: held.map(\.operationID), replayed: false) }
        let freshIDs = Set(fresh.map(\.operationID))
        let retry = held.filter { !known.contains($0.operationID) && !freshIDs.contains($0.operationID) }
        let sortsLast =
            local.max(by: NativeSyncCommand.precedes).map { NativeSyncCommand.precedes($0, fresh[0]) } ?? true
        var appendable = sortsLast && retry.isEmpty
        let tail = local.map(\.order).max() ?? 0
        var result: (book: LedgerBook, rejected: [UUID])
        if appendable {
            result = try Self.apply(fresh, to: current.book, after: tail)
        } else {
            // Rebuilding needs the full history; refuse instead of dropping records that it cannot reproduce.
            guard Self.sameRecords(try Self.rebuild(local, spaceID: spaceID).book, current.book) else {
                throw NativeSyncError.notRebuildable
            }
            result = try Self.rebuild(local + fresh + retry, spaceID: spaceID)
            // Held commands stay held for good. When the rebuild gives the book that an append gives, keep the
            // append, so older reads and prepared reviews stay valid.
            if sortsLast, try Self.apply(fresh, to: current.book, after: tail).book == result.book {
                appendable = true
            }
        }
        let identity = current.identity ?? makeIdentity()
        // A rebuilt book can repeat an earlier generation, so a new access generation voids every older read.
        if !appendable { identity.accessGeneration += 1 }
        var orders = Dictionary(uniqueKeysWithValues: local.map { ($0.operationID, $0.order) })
        for command in fresh + retry { orders[command.operationID] = command.order }
        let journal = Set(result.book.journal.map(\.command.identity.operationID))
        try save(
            result.book, orders: orders.filter { journal.contains($0.key) }, record: current.record,
            identity: identity, isNew: current.identity == nil, in: context)
        return .init(rejected: result.rejected, replayed: !appendable)
    }

    nonisolated private func save(  // swiftlint:disable:this function_parameter_count
        _ book: LedgerBook, orders: [UUID: UInt64], record: StoredLedgerSnapshot?,
        identity: StoredLocalLedgerIdentity, isNew: Bool, in context: ModelContext
    ) throws {
        let encoded = try LedgerArchive.encode(book)
        guard try LedgerArchive.decode(encoded, spaceID: spaceID) == book else {
            throw LedgerPersistenceError.invalidArchive
        }
        let encodedOrders = try Self.encode(orders)
        if isNew { context.insert(identity) }
        if let record {
            record.contents = encoded; record.orders = encodedOrders
        } else {
            context.insert(StoredLedgerSnapshot(spaceID: spaceID.rawValue, contents: encoded, orders: encodedOrders))
        }
        do {
            try Task.checkCancellation()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    static func syncCommands(_ book: LedgerBook, orders stored: Data?) throws -> [NativeSyncCommand] {
        let known = try orders(stored, journal: book.journal)
        return try book.journal.map { record in
            let identity = record.command.identity.operationID
            guard let order = known[identity] else { throw LedgerPersistenceError.invalidArchive }
            return .init(
                operationID: identity, order: order, committedAt: record.result.metadata.createdAt,
                payload: try NativeSyncPayloadWire.encode(record.command, units: book.units))
        }
    }

    /// The order of each journal command. A command without a stored order takes the next number after the
    /// commands before it, so a book that never had an order keeps its journal order.
    static func orders(_ stored: Data?, journal: [LedgerCommandRecord]) throws -> [UUID: UInt64] {
        var known: [String: UInt64] = [:]
        if let stored, !stored.isEmpty {
            guard let decoded = try? JSONDecoder().decode([String: UInt64].self, from: stored),
                decoded.values.allSatisfy({ $0 <= NativeSyncCommand.maximumOrder })
            else { throw LedgerPersistenceError.invalidArchive }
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

    private static func events(of record: LedgerCommandRecord) -> Set<UUID> {
        guard case .committed(let references) = record.result.outcome else { return [] }
        return Set(
            references.compactMap { reference in
                if case .event(let event) = reference { return event.id.rawValue }
                return nil
            })
    }

    private static func unique(_ commands: [NativeSyncCommand]) -> [NativeSyncCommand] {
        var seen: Set<UUID> = []
        return commands.filter { seen.insert($0.operationID).inserted }
    }

    /// Applies commands at their own commit time; a command that the book refuses is skipped and reported. So is
    /// a command whose order is more than `maximumOrderGap` above the newest accepted order before it: `newest` is
    /// the largest order in the journal of `start`. Only an accepted command raises it, so the journal alone gives
    /// the same decisions as the journal with the refused commands.
    private static func apply(
        _ commands: [NativeSyncCommand], to start: LedgerBook, after newest: UInt64
    ) throws -> (book: LedgerBook, rejected: [UUID]) {
        var book = start
        var rejected: [UUID] = []
        var newest = newest
        for command in commands {
            guard command.order <= NativeSyncCommand.maximumOrder,
                command.order <= newest + NativeSyncCommand.maximumOrderGap
            else {
                rejected.append(command.operationID)
                continue
            }
            do {
                let decoded = try NativeSyncPayloadWire.decode(command.payload, known: book.units)
                guard decoded.identity.operationID == command.operationID else { throw NativeSyncError.damaged }
                book = try book.applying(decoded, at: command.committedAt).book
                newest = max(newest, command.order)
            } catch { rejected.append(command.operationID) }
        }
        return (book, rejected)
    }

    static func rebuild(
        _ commands: [NativeSyncCommand], spaceID: SpaceID
    ) throws -> (book: LedgerBook, rejected: [UUID]) {
        try apply(
            unique(commands).sorted(by: NativeSyncCommand.precedes), to: LedgerBook(spaceID: spaceID), after: 0)
    }

    private static func sameRecords(_ lhs: LedgerBook, _ rhs: LedgerBook) -> Bool {
        lhs.accounts == rhs.accounts && lhs.units == rhs.units && lhs.openings == rhs.openings
            && lhs.events == rhs.events && lhs.catalog == rhs.catalog && lhs.planning == rhs.planning
            && lhs.capital == rhs.capital && lhs.trash == rhs.trash && lhs.revisions == rhs.revisions
    }
}
