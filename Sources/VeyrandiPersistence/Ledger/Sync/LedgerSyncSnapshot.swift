import CryptoKit
import Foundation
import VeyrandiApplication
import VeyrandiCore

struct LedgerSyncSnapshot {
    private struct Archive: Codable {
        let restoration: UUID?
        let book: LedgerWireBook
        let orders: [String: UInt64]
    }

    static func encode(_ book: LedgerBook, orders: [UUID: UInt64], restoration: UUID? = nil) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(
            Archive(
                restoration: restoration, book: LedgerWireBook(book),
                orders: Dictionary(uniqueKeysWithValues: orders.map { ($0.key.uuidString, $0.value) })))
    }

    struct Basis {
        let restoration: UUID?
        let contents: Data
        let digest: Data
        let book: LedgerBook
        let orders: [UUID: UInt64]

        init(_ contents: Data, space: SpaceID) throws {
            self.contents = contents
            digest = Data(SHA256.hash(data: contents))
            let archive = try JSONDecoder().decode(Archive.self, from: contents)
            restoration = archive.restoration
            book = try archive.book.value()
            var decoded: [UUID: UInt64] = [:]
            for (key, order) in archive.orders {
                guard let id = UUID(uuidString: key), decoded.updateValue(order, forKey: id) == nil,
                    order <= NativeSyncCommand.maximumOrder
                else { throw NativeSyncError.damaged }
            }
            orders = decoded
            guard archive.book.format == "veyrandi-local-ledger", book.spaceID == space,
                restoration != nil
                    || (!book.execution.purgedEventIDs.isEmpty && book.execution.importedReceipts.isEmpty),
                Set(orders.keys) == Set(book.execution.journalRows.map(\.command.identity.operationID))
            else { throw NativeSyncError.damaged }
        }
    }

    private static let prefix = Data("veyrandi-ledger-snapshot-1\n".utf8)
    private static let blockBytes = 400_000

    private struct Block: Codable {
        let digest: Data
        let count: Int
        let index: Int
        let bytes: Data
    }

    static func isBlock(_ command: NativeSyncCommand) -> Bool { command.payload.starts(with: prefix) }

    static func commands(_ contents: Data?, excluding uploaded: Set<UUID> = []) throws -> [NativeSyncCommand] {
        guard let contents else { return [] }
        let digest = Data(SHA256.hash(data: contents))
        let blocks = blockCount(contents)
        return try (0...blocks).compactMap { index in
            let block = makeBlock(contents, digest: digest, index: index)
            let id = identifier(block)
            guard !uploaded.contains(id) else { return nil }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            return NativeSyncCommand(
                operationID: id, order: UInt64(index),
                committedAt: Date(timeIntervalSinceReferenceDate: 0), payload: prefix + (try encoder.encode(block)))
        }
    }

    private static func blockCount(_ data: Data) -> Int {
        let count = data.count.quotientAndRemainder(dividingBy: blockBytes)
        return count.quotient + (count.remainder == 0 ? 0 : 1)
    }

    static func identifiers(_ contents: Data?) -> [UUID] {
        guard let contents else { return [] }
        let digest = Data(SHA256.hash(data: contents))
        return (0...blockCount(contents)).map { identifier(makeBlock(contents, digest: digest, index: $0)) }
    }

    private static func makeBlock(_ contents: Data, digest: Data, index: Int) -> Block {
        let start = min(contents.count, index * blockBytes)
        let end = min(contents.count, start + blockBytes)
        return Block(
            digest: digest, count: blockCount(contents), index: index, bytes: contents.subdata(in: start..<end))
    }

    private static func identifier(_ block: Block) -> UUID {
        let position = Data("\(block.count)/\(block.index)".utf8)
        let seed = prefix + block.digest + position + Data(SHA256.hash(data: block.bytes))
        let bytes = Array(SHA256.hash(data: seed).prefix(16))
        return UUID(
            uuid: (
                bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
            ))
    }

    static func basis(
        local: Data?, incoming: [NativeSyncCommand], space: SpaceID
    ) throws -> Basis? {
        let own = try local.map { try Basis($0, space: space) }
        let groups = try grouped(incoming, own: own)
        var bases = own.map { [$0] } ?? []
        for (digest, group) in groups {
            guard let last = group.values.first(where: { $0.index == $0.count }) else { continue }
            guard group.count - 1 == last.count else { throw NativeSyncSnapshotError.incomplete }
            var contents = Data()
            for index in 0..<last.count {
                guard let part = group[index], part.count == last.count else { throw NativeSyncError.damaged }
                contents.append(part.bytes)
            }
            let parsed = try Basis(contents, space: space)
            guard parsed.digest == digest else { throw NativeSyncError.damaged }
            bases.append(parsed)
        }
        return try latest(bases)
    }

    private static func verify(_ block: Block, against basis: Basis) throws {
        guard block.count == blockCount(basis.contents) else { throw NativeSyncError.operationConflict }
        let start = min(basis.contents.count, block.index * blockBytes)
        let end = min(basis.contents.count, start + blockBytes)
        guard basis.contents[start..<end] == block.bytes else { throw NativeSyncError.operationConflict }
    }

    private static func grouped(_ incoming: [NativeSyncCommand], own: Basis?) throws -> [Data: [Int: Block]] {
        var groups: [Data: [Int: Block]] = [:]
        for command in incoming where isBlock(command) {
            let block = try JSONDecoder().decode(Block.self, from: command.payload.dropFirst(prefix.count))
            guard command.committedAt == Date(timeIntervalSinceReferenceDate: 0), block.digest.count == 32,
                block.count >= 1, (0...block.count).contains(block.index),
                UInt64(block.index) == command.order, command.operationID == identifier(block),
                block.index == block.count ? block.bytes.isEmpty : (1...blockBytes).contains(block.bytes.count)
            else { throw NativeSyncError.damaged }
            if let own, block.digest == own.digest {
                try verify(block, against: own)
                continue
            }
            if let prior = groups[block.digest]?[block.index],
                prior.bytes != block.bytes || prior.count != block.count
            {
                throw NativeSyncError.operationConflict
            }
            groups[block.digest, default: [:]][block.index] = block
        }
        return groups
    }

    private static func latest(_ bases: [Basis]) throws -> Basis? {
        guard !bases.isEmpty else { return nil }
        guard Set(bases.map(\.restoration)).count == 1 else { throw NativeSyncError.operationConflict }
        let retired = bases.reduce(into: Set<UUID>()) { $0.formUnion($1.book.execution.purgedOperationIDs) }
        let events = bases.reduce(into: Set<EntityID<LedgerEvent>>()) { $0.formUnion($1.book.execution.purgedEventIDs) }
        guard
            let basis = bases.filter({
                $0.book.execution.purgedOperationIDs == retired && $0.book.execution.purgedEventIDs == events
            }).max(by: {
                if $0.book.generation != $1.book.generation { return $0.book.generation < $1.book.generation }
                return $0.digest.lexicographicallyPrecedes($1.digest)
            })
        else { return try reconcile(bases, retired: retired, events: events) }
        return basis
    }
}

extension LedgerSyncSnapshot {
    static func canRebuild(_ book: LedgerBook, commands: [NativeSyncCommand], snapshot: Data?) throws -> Bool {
        let rebuilt: LedgerBook
        if let snapshot {
            let basis = try LedgerSyncSnapshot.Basis(snapshot, space: book.spaceID)
            rebuilt = try project(basis, local: commands, incoming: [], held: []).book
        } else {
            guard book.execution.importedReceipts.isEmpty else { return false }
            rebuilt = try LedgerSyncJournal.rebuild(commands, spaceID: book.spaceID).book
        }
        return LedgerSyncJournal.sameRecords(rebuilt, book)
    }

    private static func identifiersForSnapshot(
        _ basis: LedgerSyncSnapshot.Basis, incoming: [NativeSyncCommand]
    ) -> [UUID] {
        LedgerSyncSnapshot.identifiers(basis.contents)
            + incoming.filter(LedgerSyncSnapshot.isBlock).map(\.operationID)
    }

    static func project(
        _ basis: LedgerSyncSnapshot.Basis, local: [NativeSyncCommand], incoming: [NativeSyncCommand],
        held: [NativeSyncCommand]
    ) throws -> (book: LedgerBook, orders: [UUID: UInt64], rejected: [UUID]) {
        let original = try LedgerSyncJournal.syncCommands(basis.book, orders: LedgerSyncJournal.encode(basis.orders))
        let closed = basis.book.execution.purgedOperationIDs
        let blockIDs = Set(identifiersForSnapshot(basis, incoming: incoming + held))
        guard
            blockIDs.isDisjoint(
                with: (local + incoming + held).filter { !LedgerSyncSnapshot.isBlock($0) }.map(\.operationID))
        else { throw NativeSyncError.operationConflict }
        let remaining = (local + incoming + held).filter {
            !LedgerSyncSnapshot.isBlock($0) && !closed.contains($0.operationID)
        }
        try NativeSyncPayloadWire.requireConsistentReceipts(local: original, held: [], incoming: remaining)
        var seen = Set(original.map(\.operationID))
        let heldIDs = Set(held.map(\.operationID))
        let tail = try remaining.filter { command in
            guard seen.insert(command.operationID).inserted else { return false }
            if let decoded = NativeSyncPayloadWire.decodeHeld(command.payload, known: basis.book.units),
                basis.book.referencesPurgedEvent(decoded)
            {
                if heldIDs.contains(command.operationID) { return false }
                throw NativeSyncError.operationConflict
            }
            return true
        }.sorted(by: NativeSyncCommand.precedes)
        let result = try LedgerSyncJournal.apply(tail, to: basis.book, after: basis.orders.values.max() ?? 0)
        let rejected = Set(result.rejected)
        var orders = basis.orders
        for command in tail where !rejected.contains(command.operationID) {
            orders[command.operationID] = command.order
        }
        return (result.book, orders, result.rejected)
    }
}

extension LedgerSyncSnapshot {
    private static func reconcile(
        _ bases: [Basis], retired: Set<UUID>, events: Set<EntityID<LedgerEvent>>
    ) throws -> Basis {
        let newest = bases.filter { basis in
            !bases.contains { other in
                let first = basis.book.execution, second = other.book.execution
                return first.purgedOperationIDs.isSubset(of: second.purgedOperationIDs)
                    && first.purgedEventIDs.isSubset(of: second.purgedEventIDs)
                    && (first.purgedOperationIDs != second.purgedOperationIDs
                        || first.purgedEventIDs != second.purgedEventIDs)
            }
        }
        let redacted = try newest.map { basis in
            let known = Set(basis.book.eventRows.map(\.id)).union(basis.book.execution.purgedEventIDs)
            guard events.isSubset(of: known) else { throw NativeSyncError.operationConflict }
            return try basis.book.redactingHistoricalEvents(events)
        }
        let closed = redacted.reduce(into: retired) { $0.formUnion($1.execution.purgedOperationIDs) }
        let normalized = try zip(newest, redacted).map { basis, book in
            let projected = try book.retainingPurgedOperations(closed)
            let accepted = Set(projected.execution.journalRows.map(\.command.identity.operationID))
            return try Basis(
                encode(
                    projected, orders: basis.orders.filter { accepted.contains($0.key) }, restoration: basis.restoration
                ),
                space: book.spaceID)
        }
        let commands = try normalized.flatMap {
            try LedgerSyncJournal.syncCommands($0.book, orders: LedgerSyncJournal.encode($0.orders))
        }
        let rebuilt = try normalized.map { basis in
            let result = try project(basis, local: [], incoming: commands, held: [])
            guard result.rejected.isEmpty else { throw NativeSyncError.operationConflict }
            return try Basis(
                encode(result.book, orders: result.orders, restoration: basis.restoration), space: basis.book.spaceID)
        }
        guard
            let best = rebuilt.max(by: { first, second in
                if first.book.generation != second.book.generation {
                    return first.book.generation < second.book.generation
                }
                return first.digest.lexicographicallyPrecedes(second.digest)
            }),
            rebuilt.allSatisfy({ $0.orders == best.orders && LedgerSyncJournal.sameRecords($0.book, best.book) }
            )
        else { throw NativeSyncError.operationConflict }
        return best
    }
}

private extension LedgerBook {
    func retainingPurgedOperations(_ closed: Set<UUID>) throws -> LedgerBook {
        try .init(
            spaceID: spaceID, generation: generation, accounts: accounts, units: units, openings: openings,
            events: events, reconciliations: reconciliations, catalog: catalog, planning: planning, capital: capital,
            execution: .init(
                journal: journal, trash: trash, revisions: revisions, importedReceipts: execution.importedReceipts,
                purgedEventIDs: execution.purgedEventIDs, purgedOperationIDs: closed))
    }
}
