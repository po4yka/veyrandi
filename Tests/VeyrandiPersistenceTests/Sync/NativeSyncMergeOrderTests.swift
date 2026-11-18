import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSyncMergeOrderTests {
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
        // The clock of device B is 200 seconds ahead.
        _ = try await deviceB.commit(
            base.command("later clock", [.account(base.destination)]),
            expectedBasis: deviceB.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(200))
        let received = try await deviceA.merge(
            deviceB.syncCommands(spaceID: base.space).map(\.command), held: [], spaceID: base.space)
        #expect(!received.replayed)
        // Device A adds a unit to the account from device B, 100 seconds before that account by its own clock.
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
        // The order survives a reopen of the store.
        let reopened = try folder.repository("a", base)
        #expect(try await reopened.syncCommands(spaceID: base.space).map(\.command) == journal)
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
        // The command before it has order 1.
        let jump = command(order: 1 + NativeSyncCommand.maximumOrderGap + 1)
        let appended = try await device.merge([jump], held: [], spaceID: base.space)
        #expect(appended.rejected == [sent.operationID])
        #expect(try await device.read(spaceID: base.space).ledger.accounts.count == 1)

        // A device that gets all commands at once refuses the same command.
        let fresh = try folder.repository("fresh", base)
        let together = try await fresh.merge(setup + [jump], held: [], spaceID: base.space)
        #expect(together.rejected == [sent.operationID])
        #expect(try await fresh.read(spaceID: base.space).ledger.accounts.map(\.id) == [base.source.id])

        // A refused command does not raise the order: a second jump from it is refused too, and later merges and
        // the rebuild check go on with both commands held.
        let unreadable = NativeSyncCommand(
            operationID: UUID(), order: 1 + NativeSyncCommand.maximumOrderGap, committedAt: sent.committedAt,
            payload: Data([0]))
        let pair = try await device.merge([unreadable, jump], held: [], spaceID: base.space)
        #expect(Set(pair.rejected) == [unreadable.operationID, sent.operationID])
        try await device.requireRebuildable(spaceID: base.space)

        // The next commit of the device takes the next order, and the largest allowed jump is accepted.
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
        // The unit of an account that this device does not have: the device rejects and holds it.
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

        // The second command of a third device has order 2, so it sorts after the one local command.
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

        // The missing account arrives and sorts before the held unit: the rebuild still accepts the held command.
        let healed = try await device.merge([account], held: [unit], spaceID: base.space)
        #expect(healed.replayed)
        #expect(healed.rejected.isEmpty)
        #expect(try await device.read(spaceID: base.space).ledger.units.map(\.id) == [base.destinationUnit.id])
    }
}

private struct SyncOrderFolder {
    let url = FileManager.default.temporaryDirectory.appending(path: "veyrandi-sync-order-\(UUID().uuidString)")
    init() throws { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
    func repository(_ name: String, _ base: NativeLedgerFixture) throws -> SwiftDataLedgerRepository {
        let folder = url.appending(path: name)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try SwiftDataLedgerRepository(
            storeURL: folder.appending(path: "ledger.sqlite"), spaceID: base.space, localOwner: base.owner)
    }
    func remove() { try? FileManager.default.removeItem(at: url) }
}
