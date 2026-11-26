import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence

struct NativeSyncMergeOrderTests {
    @Test("Reopening sync state retains ordered conflicts, command payloads and receipt sets")
    func receiptRowsRoundTrip() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let space = SpaceID()
        let commands = (0..<12).map { index in
            NativeSyncCommand(
                operationID: UUID(), order: UInt64(index), committedAt: Date(timeIntervalSinceReferenceDate: 2),
                payload: Data([UInt8(index)]))
        }
        let ids = Set(commands.map(\.operationID))
        var state = NativeSyncState(
            uploaded: ids, received: ids, held: commands,
            conflicts: commands.map {
                .init(operationID: $0.operationID, origin: .otherDevice, committedAt: $0.committedAt)
            })
        let store = NativeSyncStateDisk(root: folder)
        try await store.save(state, spaceID: space)
        let reopened = NativeSyncStateDisk(root: folder)
        #expect(try await reopened.read(spaceID: space) == state)
        state.dismissed.insert(commands[2].operationID)
        state.held.remove(at: 2)
        state.conflicts.remove(at: 2)
        try await reopened.save(state, spaceID: space)
        #expect(try await store.read(spaceID: space) == state)
        try await store.remove(spaceID: space, deletingBook: true)
        #expect(try await reopened.read(spaceID: space) == nil)
    }

    @Test func uploadingOnlyUnacknowledgedCommandsPreservesTheirOriginalOrderAndPayload() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let device = try folder.repository("device", fixture)
        let setup = try await device.commit(
            fixture.setup(), expectedBasis: device.read(spaceID: fixture.space).basis, at: fixture.instant)
        _ = try await device.commit(
            fixture.command("transfer", [.event(fixture.transfer())]), expectedBasis: setup.read.basis,
            at: fixture.instant)
        let all = try await device.syncCommands(spaceID: fixture.space).map(\.command)
        #expect(all.count == 2)
        let first = try #require(all.first)
        #expect(
            try await device.syncCommands(spaceID: fixture.space, excluding: [first.operationID]).map(\.command)
                == Array(all.dropFirst()))
        #expect(try await device.syncCommands(spaceID: fixture.space, excluding: Set(all.map(\.operationID))).isEmpty)
    }

    @Test("A local commit after a command from a device with a later clock stays after it in the fixed order")
    func localCommitNeverSortsBeforeTheJournalTail() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let deviceA = try folder.repository("a", base)
        let deviceB = try folder.repository("b", base)
        _ = try await deviceA.commit(
            base.command("setup", [.account(base.source)]),
            expectedBasis: deviceA.read(spaceID: base.space).basis, at: base.instant)
        _ = try await deviceB.merge(
            deviceA.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        _ = try await deviceB.commit(
            base.command("later clock", [.account(base.destination)]),
            expectedBasis: deviceB.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(200))
        let received = try await deviceA.merge(
            deviceB.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        #expect(!received.replayed)
        _ = try await deviceA.commit(
            base.command("depends on later clock", [.unit(base.destinationUnit)]),
            expectedBasis: deviceA.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(100))

        let journal = try await deviceA.syncCommands(spaceID: base.space).map(\.command)
        #expect(journal.map(\.order) == [1, 2, 3])
        #expect(journal.map(\.committedAt) == [0, 200, 100].map { base.instant.addingTimeInterval($0) })
        try await deviceA.requireRebuildable(spaceID: base.space)
        let returned = try await deviceB.merge(journal, held: [], spaceID: base.space)
        #expect(returned.rejected.isEmpty)
        #expect(!returned.replayed)
        let bookA = try await deviceA.read(spaceID: base.space).ledger
        let bookB = try await deviceB.read(spaceID: base.space).ledger
        #expect(bookA.units == bookB.units)
        #expect(bookA.accounts == bookB.accounts)
        let reopened = try folder.repository("a", base)
        #expect(try await reopened.syncCommands(spaceID: base.space).map(\.command) == journal)
    }

    @Test("An edit with an earlier time and a later revision converges on both replicas")
    func earlierClockOnAnotherDevice() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let first = try folder.repository("a", base), second = try folder.repository("b", base)
        let later = base.instant.addingTimeInterval(20), earlier = base.instant.addingTimeInterval(19)
        _ = try await first.commit(base.setup(), expectedBasis: first.read(spaceID: base.space).basis, at: later)
        _ = try await second.merge(
            first.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        let edit = try Account(id: base.source.id, metadata: base.source.metadata, name: "Changed", type: .bank)
        let expected = ExpectedLedgerRevision(
            target: .account(.init(spaceID: base.space, id: edit.id)), revision: .initial)
        let command = try base.command(
            "rename", [.account(edit)], identity: .init(payloadDigest: "rename", expectedRevisions: [expected]))
        _ = try await second.commit(command, expectedBasis: second.read(spaceID: base.space).basis, at: earlier)
        let received = try await first.merge(
            second.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        #expect(received.rejected.isEmpty)
        let book = try await first.read(spaceID: base.space).ledger
        #expect(try await second.read(spaceID: base.space).ledger == book)
        #expect(book.accounts.first { $0.id == edit.id }?.metadata.updatedAt == later)
        #expect(book.journal.last?.result.metadata.createdAt == earlier)
        try await first.requireRebuildable(spaceID: base.space)
    }

    @Test("An order above the limit is refused, and the largest order is refused without a stop of later commits")
    func orderLimitIsEnforced() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let device = try folder.repository("device", base)
        let other = try folder.repository("other", base)
        _ = try await other.commit(
            base.command("account", [.account(base.source)]),
            expectedBasis: other.read(spaceID: base.space).basis, at: base.instant)
        let sent = try #require(try await other.syncCommands(spaceID: base.space).map(\.command).first)
        func command(order: UInt64) -> NativeSyncCommand {
            .init(operationID: sent.operationID, order: order, committedAt: sent.committedAt, payload: sent.payload)
        }
        await #expect(throws: NativeSyncError.damaged) {
            try await device.merge([command(order: .max)], held: [], spaceID: base.space)
        }
        #expect(try await device.read(spaceID: base.space).ledger.journal.isEmpty)
        let merged = try await device.merge(
            [command(order: NativeSyncCommand.maximumOrder)], held: [], spaceID: base.space)
        #expect(merged.rejected == [sent.operationID])
        let read = try await device.read(spaceID: base.space)
        #expect(read.ledger.journal.isEmpty)
        _ = try await device.commit(
            base.command("next", [.account(base.destination)]), expectedBasis: read.basis, at: base.instant)
        #expect(try await device.syncCommands(spaceID: base.space).map(\.command.order) == [1])
    }

    @Test("A command far above the command before it is refused on every device, and commits go on")
    func orderJumpIsRefused() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let device = try folder.repository("device", base)
        let other = try folder.repository("other", base)
        _ = try await device.commit(
            base.command("setup", [.account(base.source)]),
            expectedBasis: device.read(spaceID: base.space).basis, at: base.instant)
        let setup = try await device.syncCommands(spaceID: base.space).map(\.command)
        _ = try await other.merge(setup, held: [], spaceID: base.space)
        _ = try await other.commit(
            base.command("account", [.account(base.destination)]),
            expectedBasis: other.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(10))
        let sent = try #require(try await other.syncCommands(spaceID: base.space).map(\.command).last)
        func command(order: UInt64) -> NativeSyncCommand {
            .init(operationID: sent.operationID, order: order, committedAt: sent.committedAt, payload: sent.payload)
        }
        let jump = command(order: 1 + NativeSyncCommand.maximumOrderGap + 1)
        let appended = try await device.merge([jump], held: [], spaceID: base.space)
        #expect(appended.rejected == [sent.operationID])
        #expect(try await device.read(spaceID: base.space).ledger.accounts.count == 1)

        let fresh = try folder.repository("fresh", base)
        let together = try await fresh.merge(setup + [jump], held: [], spaceID: base.space)
        #expect(together.rejected == [sent.operationID])
        #expect(try await fresh.read(spaceID: base.space).ledger.accounts.map(\.id) == [base.source.id])

        let unreadable = NativeSyncCommand(
            operationID: UUID(), order: 1 + NativeSyncCommand.maximumOrderGap, committedAt: sent.committedAt,
            payload: Data([0]))
        let pair = try await device.merge([unreadable, jump], held: [], spaceID: base.space)
        #expect(Set(pair.rejected) == [unreadable.operationID, sent.operationID])
        try await device.requireRebuildable(spaceID: base.space)

        let read = try await device.read(spaceID: base.space)
        _ = try await device.commit(
            base.command("unit", [.unit(base.sourceUnit)]), expectedBasis: read.basis,
            at: base.instant.addingTimeInterval(20))
        #expect(try await device.syncCommands(spaceID: base.space).map(\.command.order) == [1, 2])
        let allowed = try await device.merge(
            [command(order: 2 + NativeSyncCommand.maximumOrderGap)], held: [unreadable, jump], spaceID: base.space)
        #expect(allowed.rejected == [unreadable.operationID])
        #expect(try await device.read(spaceID: base.space).ledger.accounts.count == 2)
    }

    @Test("A held command does not force a rebuild when the incoming command changes nothing before it")
    func heldCommandKeepsTheAppendPath() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let device = try folder.repository("device", base)
        _ = try await device.commit(
            base.command("setup", [.account(base.source)]),
            expectedBasis: device.read(spaceID: base.space).basis, at: base.instant)
        let other = try folder.repository("other", base)
        _ = try await other.commit(
            base.command("account", [.account(base.destination)]),
            expectedBasis: other.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(10))
        _ = try await other.commit(
            base.command("unit", [.unit(base.destinationUnit)]),
            expectedBasis: other.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(20))
        let otherCommands = try await other.syncCommands(spaceID: base.space).map(\.command)
        let account = otherCommands[0], unit = otherCommands[1]
        let first = try await device.merge([unit], held: [], spaceID: base.space)
        #expect(first.rejected == [unit.operationID])

        let third = try folder.repository("third", base)
        let metadata = try RecordMetadata(spaceID: base.space, createdAt: base.instant)
        for name in ["Unused", "Third"] {
            _ = try await third.commit(
                base.command(name, [.account(Account(metadata: metadata, name: name, type: .cash))]),
                expectedBasis: third.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(30))
        }
        let incoming = [try #require(try await third.syncCommands(spaceID: base.space).map(\.command).last)]
        let before = try await device.read(spaceID: base.space).basis
        let appended = try await device.merge(incoming, held: [unit], spaceID: base.space)
        #expect(!appended.replayed)
        #expect(appended.rejected == [unit.operationID])
        let after = try await device.read(spaceID: base.space)
        #expect(after.basis.accessRevision == before.accessRevision)
        #expect(after.ledger.accounts.count == 2)

        let healed = try await device.merge([account], held: [unit], spaceID: base.space)
        #expect(healed.replayed)
        #expect(healed.rejected.isEmpty)
        #expect(try await device.read(spaceID: base.space).ledger.units.map(\.id) == [base.destinationUnit.id])
    }
}

private struct SyncOrderFolder {
    let url = FileManager.default.temporaryDirectory.appending(path: "veyrandi-sync-order-\(UUID().uuidString)")
    init() throws { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
    func repository(_ name: String, _ base: NativeLedgerFixture, at instant: Date? = nil) throws
        -> SwiftDataLedgerRepository
    {
        let folder = url.appending(path: name)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try SwiftDataLedgerRepository(
            storeURL: folder.appending(path: "ledger.sqlite"), spaceID: base.space, localOwner: base.owner,
            syncRoot: folder,
            clock: { instant ?? base.instant })
    }
    func remove() { try? FileManager.default.removeItem(at: url) }
}

struct NativeSyncPurgeTests {
    @Test("Expired history stays removed on a fresh device after an old command arrives again")
    func recoverAfterPurge() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let device = try folder.repository("a", base)
        _ = try await device.commit(
            base.setup(), expectedBasis: device.read(spaceID: base.space).basis, at: base.instant)
        let template = try base.transfer()
        let marker = "expired event note"
        let event = try LedgerEvent(
            metadata: template.metadata, dates: template.dates,
            content: .init(
                components: template.components, movements: template.movements,
                annotations: .init(note: marker)))
        let survivor = try Account(metadata: base.source.metadata, name: "Survivor", type: .cash)
        let secret = "private-expired-transfer"
        let mixed = try base.command(secret, [.account(survivor), .event(event)], detailed: true)
        _ = try await device.commit(
            mixed, expectedBasis: device.read(spaceID: base.space).basis, at: base.instant)
        let remove = try base.command(
            "remove", [.trashEvents([event.id])],
            identity: .init(
                payloadDigest: "remove",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: base.space, id: event.id)), revision: .initial)
                ]))
        _ = try await device.commit(
            remove, expectedBasis: device.read(spaceID: base.space).basis, at: base.instant)
        let stale = try await device.syncCommands(spaceID: base.space).map(\.command)
        let stateStore = NativeSyncStateDisk(root: folder.url.appending(path: "a"))
        let before = try await savedConflict(mixed, in: stale, store: stateStore, fixture: base)
        let held = try await device.read(spaceID: base.space).ledger
        let cutoff = try #require(held.trash.first).group.purgeAfter
        #expect(try held.purgingExpiredTrash(at: cutoff.addingTimeInterval(-1)) == held)

        let expired = try folder.repository("a", base, at: cutoff)
        let book = try await expired.read(spaceID: base.space).ledger
        #expect(try await stateStore.read(spaceID: base.space)?.held.isEmpty == true)
        try await stateStore.save(before, spaceID: base.space)
        #expect(try await stateStore.read(spaceID: base.space)?.held.isEmpty == true)
        let archive = try LedgerArchive.encode(book)
        #expect(archive.range(of: Data(secret.utf8)) == nil)
        #expect(archive.range(of: Data(marker.utf8)) == nil)
        #expect(book.execution.purgedEventIDs == [event.id])
        #expect(book.execution.purgedOperationIDs == [mixed.identity.operationID, remove.identity.operationID])
        #expect(book.trash.isEmpty && book.events.isEmpty)
        #expect(book.accounts.contains(survivor))
        #expect(try LedgerArchive.decode(archive, spaceID: base.space) == book)
        try await expired.requireRebuildable(spaceID: base.space)
        let current = try await expired.syncCommands(spaceID: base.space).map(\.command)
        let other = try folder.repository("b", base, at: cutoff)
        let finalBlock = try #require(current.last)
        await #expect(throws: NativeSyncSnapshotError.incomplete) {
            try await other.merge([finalBlock], held: [], spaceID: base.space)
        }
        #expect(try await other.read(spaceID: base.space).ledger.accounts.isEmpty)
        let received = try await other.merge(current + stale, held: before.held, spaceID: base.space)
        #expect(received.rejected.isEmpty)
        #expect(try await other.read(spaceID: base.space).ledger == book)
        _ = try await other.merge(stale, held: [], spaceID: base.space)
        #expect(try await other.read(spaceID: base.space).ledger == book)
        try await other.requireRebuildable(spaceID: base.space)
        let freshState = NativeSyncStateDisk(root: folder.url.appending(path: "b"))
        #expect(try await freshState.read(spaceID: base.space) == nil)
        try await freshState.save(before, spaceID: base.space)
        #expect(try await freshState.read(spaceID: base.space)?.held.isEmpty == true)
        try await freshState.remove(spaceID: base.space, deletingBook: false)
        #expect(try await freshState.read(spaceID: base.space) == nil)
        try await freshState.save(before, spaceID: base.space)
        #expect(try await freshState.read(spaceID: base.space)?.held.isEmpty == true)
    }
}

extension NativeSyncPurgeTests {
    @Test("A historical group keeps the surviving event and can restore it after redaction")
    func partlyRedactedGroup() throws {
        let base = try NativeLedgerFixture()
        let first = try base.transfer()
        let second = try base.transfer()
        let initial = try LedgerBook(spaceID: base.space).applying(base.setup(), at: base.instant).book
        let active = try initial.applying(
            base.command("pair", [.event(first), .event(second)]), at: base.instant
        ).book
        let references = [first, second].map { LedgerEntityReference.event(.init(spaceID: base.space, id: $0.id)) }
        let remove = try base.command(
            "pair removal", [.trashEvents([first.id, second.id])],
            identity: .init(
                payloadDigest: "pair removal",
                expectedRevisions: references.map {
                    .init(target: $0, revision: .initial)
                }))
        let historic = try active.applying(remove, at: base.instant).book
        let redacted = try historic.redactingHistoricalEvents([first.id])
        #expect(redacted.generation == historic.generation)
        #expect(redacted.execution.purgedOperationIDs.contains(remove.identity.operationID))
        let group = try #require(redacted.trash.first)
        #expect(group.priorEvents == [second])
        let remapped = try LedgerRestore.rebuild(redacted, destination: SpaceID()).book
        let removalID = try #require(remapped.trash.first).group.removalCommand.id.rawValue
        #expect(remapped.execution.purgedOperationIDs.contains(removalID))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(redacted), spaceID: base.space) == redacted)
        let restore = try base.command(
            "restore surviving event", [.restore(group.group.id)],
            identity: .init(
                payloadDigest: "restore surviving event",
                expectedRevisions: [
                    .init(target: references[1], revision: Revision(1))
                ]))
        let restored = try redacted.applying(restore, at: base.instant.addingTimeInterval(1)).book
        #expect(restored.trash.isEmpty)
        #expect(restored.events.map(\.id) == [second.id])
        #expect(restored.events.first?.metadata.state.hasFinancialEffect == true)
    }
}

extension NativeSyncPurgeTests {
    @Test("Independent removals on two devices converge after both recovery windows end")
    func concurrentPurges() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let deviceA = try folder.repository("a", base)
        let deviceB = try folder.repository("b", base)
        let first = try base.transfer(), second = try base.transfer()
        for command in [try base.setup(), try base.command("pair", [.event(first), .event(second)])] {
            _ = try await deviceA.commit(
                command, expectedBasis: deviceA.read(spaceID: base.space).basis, at: base.instant)
        }
        _ = try await deviceB.merge(
            deviceA.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        for (device, event) in [(deviceA, first), (deviceB, second)] {
            let removal = try base.command(
                "remove", [.trashEvents([event.id])],
                identity: .init(
                    payloadDigest: "remove",
                    expectedRevisions: [
                        .init(target: .event(.init(spaceID: base.space, id: event.id)), revision: .initial)
                    ]))
            _ = try await device.commit(
                removal, expectedBasis: device.read(spaceID: base.space).basis, at: base.instant)
        }
        let group = try #require(try await deviceA.read(spaceID: base.space).ledger.trash.first)
        let purgedA = try folder.repository("a", base, at: group.group.purgeAfter)
        let purgedB = try folder.repository("b", base, at: group.group.purgeAfter)
        let recordsA = try await purgedA.syncCommands(spaceID: base.space).map(\.command)
        _ = try await purgedA.merge(
            purgedB.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        _ = try await purgedB.merge(recordsA, held: [], spaceID: base.space)
        let resultA = try await purgedA.read(spaceID: base.space).ledger
        let resultB = try await purgedB.read(spaceID: base.space).ledger
        #expect(resultA == resultB)
        #expect(resultA.execution.purgedEventIDs == [first.id, second.id])
        #expect(resultA.events.isEmpty && resultA.trash.isEmpty)
        #expect(resultA.accounts == [base.source, base.destination])
        try await purgedB.requireRebuildable(spaceID: base.space)
    }
}

extension NativeSyncPurgeTests {
    @Test("Expiry cannot create a sync baseline for unverified imported records")
    func unverifiedImportStaysLocal() async throws {
        let base = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let first = try LedgerBook(spaceID: base.space).applying(base.setup(), at: base.instant).book
        let event = try base.transfer()
        let active = try first.applying(base.command("transfer", [.event(event)]), at: base.instant).book
        let removal = try base.command(
            "remove", [.trashEvents([event.id])],
            identity: .init(
                payloadDigest: "remove",
                expectedRevisions: [.init(target: .event(.init(spaceID: base.space, id: event.id)), revision: .initial)]
            ))
        let trashed = try active.applying(removal, at: base.instant).book
        let restored = try LedgerRestore.rebuild(trashed, destination: SpaceID()).book
        let cutoff = try #require(restored.trash.first).group.purgeAfter
        let descriptor = try NativeLocalBook(
            spaceID: restored.spaceID, storeID: UUID(), name: "Restored",
            location: .current(ledgerFilename: "restored.sqlite"))
        _ = try NativeLocalDataDisk.install(book: restored, descriptor: descriptor, root: folder.url, owner: base.owner)
        let ledger = try SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: folder.url), spaceID: restored.spaceID,
            localOwner: base.owner, clock: { cutoff })
        let book = try await ledger.read(spaceID: restored.spaceID).ledger
        #expect(book.trash.isEmpty && book.events.isEmpty)
        #expect(book.accounts == restored.accounts)
        #expect(try await ledger.syncCommands(spaceID: restored.spaceID).isEmpty)
        await #expect(throws: NativeSyncError.notRebuildable) {
            try await ledger.requireRebuildable(spaceID: restored.spaceID)
        }
    }
}

private func savedConflict(
    _ mixed: LedgerCommand, in source: [NativeSyncCommand], store: NativeSyncStateDisk, fixture: NativeLedgerFixture
) async throws -> NativeSyncState {
    let receipt = try #require(source.first { $0.operationID == mixed.identity.operationID })
    let competing = try fixture.command("other device", mixed.operations)
    let unknown = try NativeSyncCommand(
        operationID: competing.identity.operationID, order: receipt.order + 1, committedAt: receipt.committedAt,
        payload: NativeSyncPayloadWire.encode(competing, units: [fixture.sourceUnit, fixture.destinationUnit]))
    let state = NativeSyncState(held: [receipt, unknown])
    try await store.save(state, spaceID: fixture.space)
    return state
}
