public import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLedgerRepository: NativeSyncLedger {
    public func syncCommands(spaceID: SpaceID, excluding uploaded: Set<UUID> = []) async throws
        -> [(command: NativeSyncCommand, events: Set<UUID>)]
    {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        let (book, stored, snapshot) = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let current = try load(makeContext())
            return (current.book, current.record?.orders, current.record?.syncSnapshot)
        }
        try await retirePayloads(in: book)
        let pending = book.journal.filter { !uploaded.contains($0.command.identity.operationID) }
        let orders = try pending.isEmpty ? [:] : Self.orders(stored, journal: book.journal)
        return try pending.map { record in
            (try Self.syncCommand(record, units: book.units, orders: orders), Self.events(of: record))
        } + LedgerSyncSnapshot.commands(snapshot, excluding: uploaded).map { ($0, []) }
    }

    nonisolated private func orderedJournal(spaceID: SpaceID) throws -> (LedgerBook, [NativeSyncCommand], Data?) {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let current = try load(makeContext())
            let commands = try Self.syncCommands(current.book, orders: current.record?.orders)
            return (current.book, commands, current.record?.syncSnapshot)
        }
    }

    public func journalEvents(spaceID: SpaceID) async throws -> [(operationID: UUID, events: Set<UUID>)] {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        let (book, snapshot) = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let current = try load(makeContext())
            return (current.book, current.record?.syncSnapshot)
        }
        try await retirePayloads(in: book)
        return book.journal.map { ($0.command.identity.operationID, Self.events(of: $0)) }
            + LedgerSyncSnapshot.identifiers(snapshot).map { ($0, []) }
    }

    public func merge(
        _ incoming: [NativeSyncCommand], held: [NativeSyncCommand], spaceID: SpaceID
    ) async throws -> NativeSyncMerge {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try gate.criticalSection.withLock { _ in try mergeLocked(incoming, held: held) }
    }

    public func requireRebuildable(spaceID: SpaceID) async throws {
        let (book, commands, snapshot) = try orderedJournal(spaceID: spaceID)
        guard try Self.canRebuild(book, commands: commands, snapshot: snapshot) else {
            throw NativeSyncError.notRebuildable
        }
    }

    static func canRebuild(_ book: LedgerBook, commands: [NativeSyncCommand], snapshot: Data?) throws -> Bool {
        let rebuilt: LedgerBook
        if let snapshot {
            let basis = try LedgerSyncSnapshot.Basis(snapshot, space: book.spaceID)
            rebuilt = try project(basis, local: commands, incoming: [], held: []).book
        } else {
            guard book.execution.importedReceipts.isEmpty else { return false }
            rebuilt = try rebuild(commands, spaceID: book.spaceID).book
        }
        return sameRecords(rebuilt, book)
    }

    public func versions(of command: NativeSyncCommand, spaceID: SpaceID) async throws -> NativeSyncConflictVersions {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        let current = try await read(spaceID: spaceID).ledger
        let decoded = try NativeSyncPayloadWire.decode(command.payload, known: current.units)
        let applied = try current.previewingRebased(decoded, committedAt: command.committedAt)
        let before = Dictionary(uniqueKeysWithValues: current.events.map { ($0.id, $0) })
        let after = Dictionary(uniqueKeysWithValues: applied.events.map { ($0.id, $0) })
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
        let held = try held + Self.heldCommands(current.record?.rejectedCommands)
        if incoming.isEmpty && held.isEmpty { return .init(held: [], replayed: false) }
        if let merged = try mergeSnapshot(incoming, held: held, current: current, in: context) { return merged }
        let journal = current.book.journal
        var orders = try Self.orders(current.record?.orders, journal: journal)
        let incoming = incoming.filter { !LedgerSyncSnapshot.isBlock($0) }
        try Self.validateReceipts(incoming, held: held, in: current.book, orders: orders)
        let fresh = Self.unique(incoming.filter { orders[$0.operationID] == nil }).sorted(
            by: NativeSyncCommand.precedes)
        guard !fresh.isEmpty else {
            return .init(held: Self.unique(held.filter { orders[$0.operationID] == nil }), replayed: false)
        }
        let freshIDs = Set(fresh.map(\.operationID))
        let retry = held.filter { orders[$0.operationID] == nil && !freshIDs.contains($0.operationID) }
        let newest = orders.values.max() ?? 0
        let sortsLast =
            newest < fresh[0].order
            || journal.allSatisfy { record in
                guard let order = orders[record.operationID] else { return false }
                return LedgerReplayEntry.local(record, order: order).position < fresh[0].position
            }
        var appendable = sortsLast && retry.isEmpty
        var result: (book: LedgerBook, rejected: [UUID])
        if appendable {
            result = try Self.apply(fresh, to: current.book, after: newest)
        } else {
            result = try Self.replay(orders: orders, adding: fresh + retry, current: current.book)
            if sortsLast, try Self.apply(fresh, to: current.book, after: newest).book == result.book {
                appendable = true
            }
        }
        let identity = current.identity ?? makeIdentity()
        if !appendable { identity.accessGeneration += 1 }
        for command in fresh + retry { orders[command.operationID] = command.order }
        let accepted = Set(result.book.journal.map(\.operationID))
        let rejectedLocal = try Self.syncCommands(in: Set(result.rejected), book: current.book, orders: orders)
        let unresolved = Self.unresolved(result.rejected, in: rejectedLocal + fresh + retry)
        try save(
            result.book, replacing: current.book, orders: orders.filter { accepted.contains($0.key) },
            record: current.record, held: unresolved,
            identity: identity, isNew: current.identity == nil, in: context)
        return .init(held: unresolved, replayed: !appendable)
    }

    nonisolated private func mergeSnapshot(
        _ incoming: [NativeSyncCommand], held: [NativeSyncCommand],
        current: (book: LedgerBook, record: StoredLedgerHead?, identity: StoredLocalLedgerIdentity?),
        in context: ModelContext
    ) throws -> NativeSyncMerge? {
        let pending = incoming + held
        let snapshot = current.record?.syncSnapshot
        guard snapshot != nil || pending.contains(where: LedgerSyncSnapshot.isBlock) else { return nil }
        let local = try Self.syncCommands(current.book, orders: current.record?.orders)
        guard let basis = try LedgerSyncSnapshot.basis(local: snapshot, incoming: pending, space: spaceID)
        else { return nil }
        if snapshot == nil, !Self.sameRecords(try Self.rebuild(local, spaceID: spaceID).book, current.book) {
            throw NativeSyncError.notRebuildable
        }
        let result = try Self.project(basis, local: local, incoming: incoming, held: held)
        if snapshot == nil, basis.restoration != nil, !Set(result.rejected).isDisjoint(with: local.map(\.operationID)) {
            throw NativeSyncError.operationConflict
        }
        let replaced = basis.contents != snapshot
        let replayed = replaced || !result.book.journal.starts(with: current.book.journal)
        let unresolved = Self.unresolved(result.rejected, in: local + pending)
        let stored = try Self.heldCommands(current.record?.rejectedCommands)
        if result.book != current.book || replaced || stored != unresolved {
            let identity = current.identity ?? makeIdentity()
            if replayed { identity.accessGeneration += 1 }
            try save(
                result.book, replacing: current.book, orders: result.orders, record: current.record, held: unresolved,
                identity: identity, isNew: current.identity == nil, in: context, snapshot: basis.contents)
        }
        return .init(held: unresolved, replayed: replayed)
    }

    nonisolated private func save(  // swiftlint:disable:this function_parameter_count
        _ book: LedgerBook, replacing old: LedgerBook, orders: [UUID: UInt64], record: StoredLedgerHead?,
        held: [NativeSyncCommand],
        identity: StoredLocalLedgerIdentity, isNew: Bool, in context: ModelContext, snapshot: Data? = nil
    ) throws {
        let header = record ?? StoredLedgerHead(spaceID: spaceID.rawValue)
        if let snapshot { header.syncSnapshot = snapshot }
        if isNew { context.insert(identity) }
        if record == nil { context.insert(header) }
        try LedgerRows.write(book, replacing: old, header: header, in: context)
        header.orders = try Self.encode(orders)
        header.newestOrder = orders.values.max() ?? 0
        header.rejectedCommands = try JSONEncoder().encode(held)
        do {
            try Task.checkCancellation()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

}
