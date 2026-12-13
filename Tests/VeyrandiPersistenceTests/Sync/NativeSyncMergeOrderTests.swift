import Foundation
import Testing
import VeyrandiApplication
@testable import VeyrandiCore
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

struct NativeExpenseReplayTests {
    @Test func aLateExpenseNearTheTailMatchesSerialHistoryAfterReopen() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let store = try folder.repository("late", fixture)
        let setup = try fixture.setup()
        var serial = try LedgerBook(spaceID: fixture.space).applying(setup, at: fixture.instant).book
        var read = try await store.commit(
            setup, expectedBasis: store.read(spaceID: fixture.space).basis, at: fixture.instant
        ).read
        let expenses = try (0..<48).map { _ in
            try fixture.command("purchase", [.event(expense(fixture))], detailed: true)
        }
        let late = try fixture.command("late purchase", [.event(expense(fixture, amount: "0.03"))], detailed: true)
        let insertion = expenses.count - 3
        let time = fixture.instant.addingTimeInterval(Double(insertion + 1))
        for (index, command) in expenses.enumerated() {
            let instant = fixture.instant.addingTimeInterval(Double(index + 2))
            read = try await store.commit(command, expectedBasis: read.basis, at: instant).read
            if index == insertion { serial = try serial.applying(late, at: time, validateCompleteBook: true).book }
            serial = try serial.applying(command, at: instant, validateCompleteBook: true).book
        }
        let wire = try NativeSyncCommand(
            operationID: late.identity.operationID, order: UInt64(insertion + 2), committedAt: time,
            payload: NativeSyncPayloadWire.encode(late, units: serial.units))
        let result = try await store.merge([wire], held: [], spaceID: fixture.space)
        #expect(result.replayed && result.held.isEmpty)
        let reopened = try folder.repository("late", fixture)
        let accepted = try await reopened.read(spaceID: fixture.space)
        #expect(accepted.ledger == serial)
        #expect(accepted.basis.accessRevision.generation > read.basis.accessRevision.generation)
        let repeated = try await reopened.merge([wire], held: [], spaceID: fixture.space)
        #expect(!repeated.replayed && repeated.held.isEmpty)
        #expect(try await reopened.read(spaceID: fixture.space) == accepted)
    }

    @Test func lateReplayUsesTheReceiversUnitsForCompoundLocalCommands() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let store = try folder.repository("currency", fixture)
        let setup = try fixture.command("empty account", [.account(fixture.source), .unit(fixture.sourceUnit)])
        let first = try await store.commit(
            setup, expectedBasis: store.read(spaceID: fixture.space).basis, at: fixture.instant)
        let unit = try AccountUnit(
            id: fixture.sourceUnit.id, metadata: fixture.sourceUnit.metadata, account: fixture.sourceUnit.account,
            currency: .usd)
        let expense = try expense(fixture, unit: unit)
        let compound = try fixture.command(
            "change currency and spend", [.unit(unit), .event(expense)],
            identity: .init(
                payloadDigest: "change and spend",
                expectedRevisions: [
                    .init(target: .unit(.init(spaceID: fixture.space, id: unit.id)), revision: .initial)
                ]
            ))
        let accepted = try await store.commit(compound, expectedBasis: first.read.basis, at: fixture.instant)
        let late = try fixture.command("late account", [.account(fixture.destination)])
        let wire = try NativeSyncCommand(
            operationID: late.identity.operationID, order: 2, committedAt: fixture.instant.addingTimeInterval(-1),
            payload: NativeSyncPayloadWire.encode(late, units: [unit]))
        await #expect(throws: NativeSyncError.notRebuildable) {
            try await store.merge([wire], held: [], spaceID: fixture.space)
        }
        #expect(try await store.read(spaceID: fixture.space) == accepted.read)
    }

    @Test func anExpenseCheckpointRequiresEveryStoredEffectToMatchItsReceipt() throws {
        let fixture = try NativeLedgerFixture()
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var serial = base
        var prefix = base
        for index in 0..<4 {
            let command = try fixture.command("purchase", [.event(expense(fixture))], detailed: true)
            serial = try serial.applying(
                command, at: fixture.instant.addingTimeInterval(Double(index)), validateCompleteBook: true
            ).book
            if index == 1 { prefix = serial }
        }
        #expect(serial.expenseReplayCheckpoint(after: base, retaining: prefix.journal.count) == prefix)
        let last = try #require(serial.events.last)
        let changed = try LedgerEvent(
            id: last.id, metadata: last.metadata,
            dates: .init(financialDate: fixture.day, recordedAt: fixture.instant.addingTimeInterval(60)),
            content: last.content)
        let divergent = try LedgerBook(
            spaceID: serial.spaceID, generation: serial.generation, accounts: serial.accounts, units: serial.units,
            openings: serial.openings, events: serial.events.dropLast() + [changed], execution: serial.execution)
        #expect(divergent.expenseReplayCheckpoint(after: base, retaining: prefix.journal.count) == nil)
    }

    @Test func expenseCheckpointKeepsOnlyTheRetainedAmountBounds() throws {
        let fixture = try NativeLedgerFixture()
        let instant = fixture.instant
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: instant).book
        let first = try fixture.command("whole", [.event(expense(fixture, amount: "1"))])
        let large = try fixture.command(
            "large", [.event(expense(fixture, amount: "1000000000000000000000000000000000000"))])
        let fraction = try fixture.command("fraction", [.event(expense(fixture, amount: "0.01"))])
        let prior = try base.applying(first, at: instant, validateCompleteBook: true).book
        let full = try prior.applying(large, at: instant, validateCompleteBook: true).book
        let cut = try #require(full.expenseReplayCheckpoint(after: base, retaining: prior.journal.count))
        let all = try #require(full.expenseReplayCheckpoint(after: base, retaining: full.journal.count))
        #expect(cut == prior && all == full)
        #expect(
            try cut.applying(fraction, at: instant) == prior.applying(fraction, at: instant, validateCompleteBook: true)
        )
        #expect(throws: DomainValidationError.precisionLoss) { try all.applying(fraction, at: instant) }
    }

    @Test(arguments: [true, false])
    func expenseCheckpointRequiresCanonicalChildTimestamps(staleComponent: Bool) throws {
        let fixture = try NativeLedgerFixture()
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let commitTime = fixture.instant.addingTimeInterval(60)
        let stamp = try RecordMetadata(spaceID: fixture.space, createdAt: commitTime)
        let stale = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let part = try EventComponent(
            metadata: staleComponent ? stale : stamp, purpose: .expense, amount: Money("1", currency: .eur))
        let movement = try AccountMovement(
            metadata: staleComponent ? stamp : stale, component: .init(spaceID: fixture.space, id: part.id),
            unit: fixture.sourceUnit, amount: part.amount.negated())
        let submitted = try LedgerEvent(
            metadata: stamp, dates: .init(financialDate: fixture.day, recordedAt: commitTime),
            content: .init(components: [part], movements: [movement]))
        let command = try fixture.command("purchase", [.event(submitted)])
        let full = try base.applying(command, at: commitTime, validateCompleteBook: true).book
        #expect(full.expenseReplayCheckpoint(after: base, retaining: full.journal.count) == full)
        let inconsistent = try LedgerBook(
            spaceID: full.spaceID, generation: full.generation, accounts: full.accounts, units: full.units,
            openings: full.openings, events: [submitted], execution: full.execution)
        #expect(inconsistent.expenseReplayCheckpoint(after: base, retaining: full.journal.count) == nil)
    }

    @Test func batchReplayChecksEachReceiptAtTheDecimalLimit() throws {
        let fixture = try NativeLedgerFixture()
        let account = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let large = try expense(fixture, amount: "1000000000000000000000000000000000000")
        let later = try LedgerEvent(
            metadata: large.metadata,
            dates: .init(financialDate: fixture.day.adding(days: 1), recordedAt: fixture.instant),
            content: large.content)
        let whole = try fixture.command("whole", [.event(later)])
        let cent = try fixture.command("cent", [.event(expense(fixture, amount: "0.01"))])
        let rest = try fixture.command("rest", [.event(expense(fixture, amount: "0.99"))])
        try assertSerialEquality([whole, cent, rest], from: account, fixture: fixture, rejected: [cent, rest])
        try assertSerialEquality([cent, rest, whole], from: account, fixture: fixture, rejected: [])
    }

    @Test func expenseRunsMatchSerialReplayAcrossEditsTrashDuplicatesAndConflicts() throws {
        let fixture = try NativeLedgerFixture()
        let account = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let events = try (0..<5).map { _ in try expense(fixture) }
        let initial = try events.map { try fixture.command("record", [.event($0)], detailed: true) }
        let target = LedgerEntityReference.event(.init(spaceID: fixture.space, id: events[0].id))
        let change = try fixture.command(
            "correct", [.event(events[0])],
            identity: .init(
                payloadDigest: "correct", expectedRevisions: [.init(target: target, revision: .initial)]),
            detailed: true)
        let stale = try fixture.command(
            "stale", [.event(events[0])],
            identity: .init(
                payloadDigest: "stale", expectedRevisions: [.init(target: target, revision: .initial)]))
        let remove = try fixture.command(
            "trash", [.trashEvents([events[0].id])],
            identity: .init(
                payloadDigest: "trash", expectedRevisions: [.init(target: target, revision: .init(1))]))
        let duplicate = try fixture.command("same item, new operation", [.event(events[4])])
        let inputs = initial + [change, stale, remove, initial[4], initial[1], duplicate]
        try assertSerialEquality(inputs, from: account, fixture: fixture, rejected: [stale, duplicate])
    }

    @Test func aSharedComponentAmongNewExpensesRejectsJustTheInvalidRecord() throws {
        let fixture = try NativeLedgerFixture()
        let account = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let first = try expense(fixture)
        let overlap = try LedgerEvent(metadata: first.metadata, dates: first.dates, content: first.content)
        let accepted = try fixture.command("one", [.event(first)])
        let conflict = try fixture.command("overlap", [.event(overlap)])
        let last = try fixture.command("three", [.event(expense(fixture))])
        try assertSerialEquality([accepted, conflict, last], from: account, fixture: fixture, rejected: [conflict])
    }

    @Test func reopenedBooksKeepExactBoundsAndTheOriginalRetryReceipt() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try SyncOrderFolder()
        defer { folder.remove() }
        let first = try folder.repository("expense", fixture)
        let setup = try await first.commit(
            fixture.setup(), expectedBasis: first.read(spaceID: fixture.space).basis, at: fixture.instant)
        let large = try fixture.command(
            "large", [.event(expense(fixture, amount: "1000000000000000000000000000000000000"))])
        let accepted = try await first.commit(large, expectedBasis: setup.read.basis, at: fixture.instant)
        let reopened = try folder.repository("expense", fixture)
        let retry = try await reopened.commit(large, expectedBasis: setup.read.basis, at: fixture.instant)
        #expect(retry.application.replayed && retry.read == accepted.read)
        let fraction = try fixture.command("fraction", [.event(expense(fixture, amount: "0.01"))])
        await #expect(throws: DomainValidationError.precisionLoss) {
            try await reopened.commit(fraction, expectedBasis: accepted.read.basis, at: fixture.instant)
        }
        #expect(try await reopened.read(spaceID: fixture.space) == accepted.read)
        let whole = try fixture.command("whole", [.event(expense(fixture, amount: "1"))])
        let expected = try accepted.read.ledger.applying(whole, at: fixture.instant, validateCompleteBook: true)
        let result = try await reopened.commit(whole, expectedBasis: accepted.read.basis, at: fixture.instant)
        #expect(result.application == expected)
        #expect(try await first.read(spaceID: fixture.space) == result.read)
    }

    @Test func appendingExpensesPreservesRefundAllocationsAndPairedTransferSides() throws {
        let fixture = try NativeLedgerFixture()
        let destination = try NativeLedgerFixture()
        var account = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let other = try LedgerBook(spaceID: destination.space).applying(destination.setup(), at: fixture.instant).book
        let purchase = try expense(fixture)
        account = try account.applying(fixture.command("record", [.event(purchase)]), at: fixture.instant).book
        let amount = try Money("0.50", currency: .eur)
        let refund = try NativePurchaseRefund.prepare(
            of: purchase, amount: amount, on: fixture.day, read: fixture.read(account),
            stamp: (fixture.device, fixture.instant))
        let transfer = try NativeBookTransfer(
            source: .init(read: fixture.read(account), unit: fixture.sourceUnit, authority: nil),
            destination: .init(read: destination.read(other), unit: destination.sourceUnit, authority: nil),
            amount: amount, received: amount, date: fixture.day, device: fixture.device, at: fixture.instant)
        #expect(refund.independentExpense == nil)
        #expect(transfer.outgoing.command.independentExpense == nil)
        let fresh = try (0..<2).map { _ in try fixture.command("ordinary", [.event(expense(fixture))]) }
        let commands = [refund, transfer.outgoing.command] + fresh
        try assertSerialEquality(commands, from: account, fixture: fixture, rejected: [])
        for command in commands { account = try account.applying(command, at: fixture.instant).book }
        #expect(try NativePurchaseRefund.remaining(of: purchase, in: account) == Money("0.75", currency: .eur))
        let side = try #require(account.events.first { $0.id == transfer.outgoing.event.id })
        try transfer.correlation.requireSideEvents(source: side, destination: transfer.incoming.event)
    }

    @Test func anIndependentExpenseCannotReuseAPurgedEventOrOperation() throws {
        let fixture = try NativeLedgerFixture()
        let event = try expense(fixture)
        let original = try fixture.command("first", [.event(event)])
        let survivor = try fixture.command("second", [.event(expense(fixture))])
        var book = try LedgerBook(spaceID: fixture.space)
        for command in [try fixture.setup(), original, survivor] {
            book = try book.applying(command, at: fixture.instant).book
        }
        let removal = try fixture.command(
            "remove", [.trashEvents([event.id])],
            identity: .init(
                payloadDigest: "remove",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: fixture.space, id: event.id)), revision: .initial)
                ]))
        let removed = try book.applying(removal, at: fixture.instant).book
        let cutoff = try #require(removed.trash.first).group.purgeAfter
        let purged = try removed.purgingExpiredTrash(at: cutoff)
        let redelivery = try fixture.command("reuse event", [.event(event)])
        let fresh = try fixture.command("fresh", [.event(expense(fixture))])
        try assertSerialEquality(
            [original, redelivery, fresh], from: purged, fixture: fixture, rejected: [original, redelivery])
    }

    private func assertSerialEquality(
        _ inputs: [LedgerCommand], from start: LedgerBook, fixture: NativeLedgerFixture, rejected: [LedgerCommand]
    ) throws {
        var expected = start
        var refused: [UUID] = []
        let wire = try inputs.enumerated().map { index, command in
            let instant = fixture.instant.addingTimeInterval(Double(index + 1))
            do { expected = try expected.applying(command, at: instant, validateCompleteBook: true).book } catch {
                refused.append(command.identity.operationID)
            }
            return try NativeSyncCommand(
                operationID: command.identity.operationID, order: UInt64(index + 2), committedAt: instant,
                payload: NativeSyncPayloadWire.encode(command, units: start.units))
        }
        let replayed = try LedgerSyncJournal.apply(wire, to: start, after: 1)
        #expect(refused == rejected.map(\.identity.operationID))
        #expect(replayed.rejected == refused)
        #expect(replayed.book == expected)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(replayed.book), spaceID: fixture.space) == expected)
    }

    private func expense(_ fixture: NativeLedgerFixture, amount: String = "1.25", unit: AccountUnit? = nil) throws
        -> LedgerEvent
    {
        let unit = unit ?? fixture.sourceUnit
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let part = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money(amount, currency: unit.currency))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: part.id),
            unit: unit, amount: part.amount.negated())
        return try .init(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [part], movements: [movement]))
    }
}
