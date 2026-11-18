public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataLedgerRepository: NativeSyncLedger {
    public func syncCommands(spaceID: SpaceID) async throws -> [(command: NativeSyncCommand, events: Set<UUID>)] {
        let book = try await read(spaceID: spaceID).ledger
        return try book.journal.map { record in
            (try Self.syncCommand(record, units: book.units), Self.events(of: record))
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
        let book = try await read(spaceID: spaceID).ledger
        let commands = try book.journal.map { try Self.syncCommand($0, units: book.units) }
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
        let local = try current.book.journal.map { try Self.syncCommand($0, units: current.book.units) }
        let known = Set(local.map(\.operationID))
        let fresh = Self.unique(incoming.filter { !known.contains($0.operationID) }).sorted(
            by: NativeSyncCommand.precedes)
        guard !fresh.isEmpty else { return .init(rejected: held.map(\.operationID), replayed: false) }
        let freshIDs = Set(fresh.map(\.operationID))
        let retry = held.filter { !known.contains($0.operationID) && !freshIDs.contains($0.operationID) }
        let sortsLast =
            local.max(by: NativeSyncCommand.precedes).map { NativeSyncCommand.precedes($0, fresh[0]) } ?? true
        var appendable = sortsLast && retry.isEmpty
        var result: (book: LedgerBook, rejected: [UUID])
        if appendable {
            result = try Self.apply(fresh, to: current.book)
        } else {
            // Rebuilding needs the full history; refuse instead of dropping records that it cannot reproduce.
            guard Self.sameRecords(try Self.rebuild(local, spaceID: spaceID).book, current.book) else {
                throw NativeSyncError.notRebuildable
            }
            result = try Self.rebuild(local + fresh + retry, spaceID: spaceID)
            // Held commands stay held for good. When the rebuild gives the book that an append gives, keep the
            // append, so older reads and prepared reviews stay valid.
            if sortsLast, try Self.apply(fresh, to: current.book).book == result.book { appendable = true }
        }
        let identity = current.identity ?? makeIdentity()
        // A rebuilt book can repeat an earlier generation, so a new access generation voids every older read.
        if !appendable { identity.accessGeneration += 1 }
        try save(result.book, record: current.record, identity: identity, isNew: current.identity == nil, in: context)
        return .init(rejected: result.rejected, replayed: !appendable)
    }

    nonisolated private func save(
        _ book: LedgerBook, record: StoredLedgerSnapshot?, identity: StoredLocalLedgerIdentity, isNew: Bool,
        in context: ModelContext
    ) throws {
        let encoded = try LedgerArchive.encode(book)
        guard try LedgerArchive.decode(encoded, spaceID: spaceID) == book else {
            throw LedgerPersistenceError.invalidArchive
        }
        if isNew { context.insert(identity) }
        if let record {
            record.contents = encoded
        } else {
            context.insert(StoredLedgerSnapshot(spaceID: spaceID.rawValue, contents: encoded))
        }
        do {
            try Task.checkCancellation()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    static func syncCommand(_ record: LedgerCommandRecord, units: [AccountUnit]) throws -> NativeSyncCommand {
        .init(
            operationID: record.command.identity.operationID, committedAt: record.result.metadata.createdAt,
            payload: try NativeSyncPayloadWire.encode(record.command, units: units))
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

    /// Applies commands at their own commit time; a command that the book refuses is skipped and reported.
    private static func apply(
        _ commands: [NativeSyncCommand], to start: LedgerBook
    ) throws -> (book: LedgerBook, rejected: [UUID]) {
        var book = start
        var rejected: [UUID] = []
        for command in commands {
            do {
                let decoded = try NativeSyncPayloadWire.decode(command.payload, known: book.units)
                guard decoded.identity.operationID == command.operationID else { throw NativeSyncError.damaged }
                book = try book.applying(decoded, at: command.committedAt).book
            } catch { rejected.append(command.operationID) }
        }
        return (book, rejected)
    }

    static func rebuild(
        _ commands: [NativeSyncCommand], spaceID: SpaceID
    ) throws -> (book: LedgerBook, rejected: [UUID]) {
        try apply(unique(commands).sorted(by: NativeSyncCommand.precedes), to: LedgerBook(spaceID: spaceID))
    }

    private static func sameRecords(_ lhs: LedgerBook, _ rhs: LedgerBook) -> Bool {
        lhs.accounts == rhs.accounts && lhs.units == rhs.units && lhs.openings == rhs.openings
            && lhs.events == rhs.events && lhs.catalog == rhs.catalog && lhs.planning == rhs.planning
            && lhs.capital == rhs.capital && lhs.trash == rhs.trash && lhs.revisions == rhs.revisions
    }
}
