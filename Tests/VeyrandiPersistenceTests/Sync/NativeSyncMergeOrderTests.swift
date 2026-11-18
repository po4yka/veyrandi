import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSyncMergeOrderTests {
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

        let third = try folder.repository("third", base)
        let metadata = try RecordMetadata(spaceID: base.space, createdAt: base.instant)
        _ = try await third.commit(
            base.command("third", [.account(Account(metadata: metadata, name: "Third", type: .cash))]),
            expectedBasis: third.read(spaceID: base.space).basis, at: base.instant.addingTimeInterval(30))
        let incoming = try await third.syncCommands(spaceID: base.space).map(\.command)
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
