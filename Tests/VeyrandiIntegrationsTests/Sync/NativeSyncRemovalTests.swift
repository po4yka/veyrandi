import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncRemovalTests {
    let records: NativeSyncRecords
    let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    func at(_ seconds: Double) -> Date { records.start.addingTimeInterval(seconds) }

    func devices(_ count: Int) async throws -> ([NativeSyncTestDevice], NativeSyncRecoveryKit) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic device 1")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: at(1))
        var all = [first]
        for index in 1..<count {
            let next = try NativeSyncTestDevice(
                space: records.space, cloud: cloud, name: "Synthetic device \(index + 1)")
            try await next.engine.join(kit)
            _ = try await next.engine.sync(at: at(Double(index) * 10))
            all.append(next)
        }
        _ = try await first.engine.sync(at: at(100))
        return (all, kit)
    }

    @discardableResult
    func remove(
        _ removed: [NativeSyncTestDevice], on owner: NativeSyncTestDevice, grants: Bool = true
    ) async throws -> (NativeSyncRemovalKit, NativeSyncRemovalResult) {
        _ = try await owner.engine.startRemoval(at: at(200))
        var ids: Set<UUID> = []
        for device in removed { ids.insert(try await device.recordID()) }
        let kit = try await owner.engine.makeRemoval(removing: ids, grants: grants)
        return (kit, try await owner.engine.completeRemoval())
    }

    private struct EnteredRecord: Encodable {
        let publicKey: Data
        let syncID: Data
        let entered: Date?
        let author: UUID
        let name: String
        let lastSync: Date
        let account: String
        let participant: String?
    }

    func confirm(_ device: NativeSyncTestDevice, in copy: NativeSyncTestDevice, at instant: Date) async throws {
        let key = try #require(try await copy.keys.key(spaceID: records.space))
        try await confirm(device, key: key, salt: try await salt(of: copy), at: instant)
    }

    func confirm(_ device: NativeSyncTestDevice, key: NativeSyncKey, salt: Data, at instant: Date) async throws {
        let crypto = CryptoKitSyncCrypto()
        let grant = try #require(await device.keys.grantKey(spaceID: records.space))
        let body = try JSONEncoder().encode(
            EnteredRecord(
                publicKey: grant.publicKey, syncID: grant.syncID.bytes, entered: instant, author: UUID(),
                name: "Synthetic iPad", lastSync: instant, account: "digest", participant: nil))
        let envelope = try crypto.seal(
            body,
            header: .init(
                spaceID: records.space, objectID: grant.syncID.recordID, epoch: 1,
                format: NativeSyncHeader.deviceFormat),
            key: key)
        try await cloud.write(envelope, salt: salt)
    }

    func salt(of device: NativeSyncTestDevice) async throws -> Data {
        try #require(try await device.state.read(spaceID: records.space)?.salt)
    }

    func syncID(of device: NativeSyncTestDevice) async throws -> NativeSyncID {
        try #require(await device.keys.grantKey(spaceID: records.space)).syncID
    }

    func expense(on device: NativeSyncTestDevice, at seconds: Double) async throws -> UUID {
        try await device.commit([.event(try records.expense("4.20"))], at: at(seconds)).identity.operationID
    }

    func noValue(_ operation: UUID) throws -> NativeSyncEnvelope {
        try NativeSyncEnvelope(
            header: .init(spaceID: records.space, objectID: operation), sealed: Data(repeating: 9, count: 48))
    }

    @Test func removedDeviceKeepsItsKeys() async throws {
        let (all, _) = try await devices(2)
        let (owner, removed) = (all[0], all[1])
        defer { all.forEach { $0.remove() } }
        let before = try await removed.book().events.count
        let oldKey = try #require(try await removed.keys.key(spaceID: records.space))
        try await remove([removed], on: owner)
        let operation = try await expense(on: owner, at: 300)
        _ = try await owner.engine.sync(at: at(310))
        let stored = try #require(
            await cloud.stored(operation, salt: try await salt(of: owner), spaceID: records.space)?.envelope)
        #expect(throws: (any Error).self) { try CryptoKitSyncCrypto().open(stored, key: oldKey) }
        await #expect(throws: NativeSyncError.stopStored) { _ = try await removed.engine.sync(at: at(320)) }
        #expect(try await removed.book().events.count == before)
        #expect(try await removed.keys.key(spaceID: records.space) == oldKey)
    }

    @Test func oldKitAfterARemoval() async throws {
        let (all, oldKit) = try await devices(2)
        let newcomer = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic newcomer")
        defer { (all + [newcomer]).forEach { $0.remove() } }
        try await remove([all[1]], on: all[0])
        await #expect(throws: NativeSyncError.wrongRecoveryKit) { try await newcomer.engine.join(oldKit) }
        #expect(try await newcomer.state.read(spaceID: records.space) == nil)
        #expect(try await newcomer.keys.vault(spaceID: records.space)?.key() == nil)
    }

    @Test func joinWithTheNewKit() async throws {
        let (all, _) = try await devices(2)
        let newcomer = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic newcomer")
        defer { (all + [newcomer]).forEach { $0.remove() } }
        _ = try await expense(on: all[0], at: 150)
        _ = try await all[0].engine.sync(at: at(160))
        let (kit, _) = try await remove([all[1]], on: all[0])
        try await newcomer.engine.join(kit.kit)
        _ = try await newcomer.engine.sync(at: at(400))
        #expect(try await newcomer.book().events == all[0].book().events)
        #expect(try await newcomer.engine.status().damaged == 0)
    }

    @Test func joinAfterARemoval() async throws {
        let (all, _) = try await devices(2)
        let (owner, removed) = (all[0], all[1])
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await remove([removed], on: owner)
        #expect(!(try await owner.engine.sync(at: at(300)).devices.contains { $0.name == "Synthetic device 2" }))
        try await removed.engine.join(kit.kit)
        #expect(try await removed.engine.sync(at: at(310)).enabled)
        #expect(try await owner.engine.sync(at: at(320)).devices.contains { $0.name == "Synthetic device 2" })
    }

    @Test func removedDeviceWritesIntoTheNewCopy() async throws {
        let (all, _) = try await devices(2)
        let (owner, removed) = (all[0], all[1])
        let newcomer = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic newcomer")
        defer { (all + [newcomer]).forEach { $0.remove() } }
        let oldKey = try #require(try await removed.keys.key(spaceID: records.space))
        let (kit, _) = try await remove([removed], on: owner)
        let envelope = try CryptoKitSyncCrypto().seal(
            Data(repeating: 1, count: 24), header: .init(spaceID: records.space, objectID: UUID()), key: oldKey)
        try await cloud.write(envelope, salt: try await salt(of: owner))
        #expect(try await owner.engine.sync(at: at(310)).damaged == 1)
        try await newcomer.engine.join(kit.kit)
        #expect(try await newcomer.engine.sync(at: at(320)).damaged == 1)
        #expect(try await newcomer.book().events == owner.book().events)
    }

    @Test func removalDuringASyncOfTheRemovedDevice() async throws {
        let (all, _) = try await devices(2)
        let (owner, removed) = (all[0], all[1])
        defer { all.forEach { $0.remove() } }
        let before = try await removed.book().events.count
        let once = NativeSyncOnce()
        let removedID = try await removed.recordID()
        let start = at(200)
        await cloud.observeUpload {
            guard await once.first() else { return }
            do {
                _ = try await owner.engine.startRemoval(at: start)
                _ = try await owner.engine.makeRemoval(removing: [removedID], grants: true)
                _ = try await owner.engine.completeRemoval()
            } catch {
                Issue.record(error)
            }
        }
        _ = try? await removed.engine.sync(at: at(250))
        #expect(await once.used)
        let held = await cloud.count
        await #expect(throws: NativeSyncError.stopStored) { _ = try await removed.engine.sync(at: at(300)) }
        #expect(await cloud.count == held)
        #expect(try await removed.book().events.count == before)
    }

    @Test func removalWithNoGrants() async throws {
        let (all, _) = try await devices(3)
        defer { all.forEach { $0.remove() } }
        try await remove([all[1]], on: all[0], grants: false)
        let salt = try await salt(of: all[0])
        #expect(await cloud.grant(for: try await syncID(of: all[2]), salt: salt, spaceID: records.space) == nil)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: at(300)) }
    }

    @Test func removalWritesAGrantForEachDeviceThatStays() async throws {
        let (all, _) = try await devices(3)
        defer { all.forEach { $0.remove() } }
        try await remove([all[1]], on: all[0])
        let salt = try await salt(of: all[0])
        #expect(await cloud.grant(for: try await syncID(of: all[2]), salt: salt, spaceID: records.space) != nil)
        #expect(await cloud.grant(for: try await syncID(of: all[1]), salt: salt, spaceID: records.space) == nil)
    }

    @Test func deviceThatJoinedAfterTheListWasShown() async throws {
        let (all, kit) = try await devices(3)
        let late = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic late device")
        defer { (all + [late]).forEach { $0.remove() } }
        let list = try await all[0].engine.startRemoval(at: at(200))
        try await late.engine.join(kit)
        _ = try await late.engine.sync(at: at(210))
        #expect(!list.devices.contains { $0.name == "Synthetic late device" })
        _ = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        _ = try await all[0].engine.completeRemoval()
        let salt = try await salt(of: all[0])
        #expect(await cloud.grant(for: try await syncID(of: late), salt: salt, spaceID: records.space) == nil)
        #expect(await cloud.grant(for: try await syncID(of: all[2]), salt: salt, spaceID: records.space) != nil)
    }

    @Test func recordsThatTheRemovingDeviceCannotOpen() async throws {
        let (all, _) = try await devices(2)
        defer { all.forEach { $0.remove() } }
        try await all[1].keys.saveEpochKey(try CryptoKitSyncCrypto().newKey(), epoch: 7, spaceID: records.space)
        _ = try await expense(on: all[1], at: 150)
        _ = try await all[1].engine.sync(at: at(160))
        _ = try await all[0].engine.sync(at: at(170))
        let list = try await all[0].engine.startRemoval(at: at(200))
        #expect(list.unopened == 2)
        _ = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        _ = try await all[0].engine.completeRemoval()
        let held = try await all[0].ledger.syncCommands(spaceID: records.space).count
        #expect(await cloud.count(salt: try await salt(of: all[0])) == held)
    }

    @Test func devicesThatDidNotConfirm() async throws {
        let (all, _) = try await devices(3)
        defer { all.forEach { $0.remove() } }
        let (_, result) = try await remove([all[1]], on: all[0])
        let staying = try await all[2].recordID()
        #expect(result.unconfirmed.map(\.id) == [staying])
        _ = try await all[0].engine.sync(at: at(300))
        #expect(try await all[0].engine.unconfirmedDevices().map(\.id) == [staying])
        try await confirm(all[2], in: all[0], at: at(310))
        _ = try await all[0].engine.sync(at: at(320))
        #expect(try await all[0].engine.unconfirmedDevices().isEmpty)
        await cloud.deleteRecord(staying)
        _ = try await all[0].engine.sync(at: at(330))
        #expect(try await all[0].engine.unconfirmedDevices().map(\.id) == [staying])
    }

    @Test func signalThatCannotBeWritten() async throws {
        let (all, _) = try await devices(2)
        defer { all.forEach { $0.remove() } }
        let previous = await cloud.key
        await cloud.changeKeyRecordBeforeSaves(3)
        let (_, result) = try await remove([all[1]], on: all[0])
        #expect(!result.signalWritten)
        let operation = try await expense(on: all[0], at: 300)
        #expect(try await all[0].engine.sync(at: at(310)).waitingCommands == 0)
        #expect(await cloud.stored(operation, salt: try await salt(of: all[0]), spaceID: records.space) != nil)
        #expect(await cloud.key == previous, "The removing device saves nothing without the condition")
    }

    @Test func commandMadeDuringARemoval() async throws {
        let (all, _) = try await devices(2)
        defer { all.forEach { $0.remove() } }
        let old = try await salt(of: all[0])
        _ = try await all[0].engine.startRemoval(at: at(200))
        let operation = try await expense(on: all[0], at: 210)
        let oldCount = await cloud.count(salt: old)
        _ = try await all[0].engine.sync(at: at(220))
        #expect(await cloud.count(salt: old) == oldCount)
        #expect(await cloud.stored(operation, salt: old, spaceID: records.space) == nil)
        _ = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        _ = try await all[0].engine.completeRemoval()
        _ = try await all[0].engine.sync(at: at(300))
        #expect(await cloud.stored(operation, salt: try await salt(of: all[0]), spaceID: records.space) != nil)
    }

    @Test func removalThatStartsDuringAStop() async throws {
        let (all, _) = try await devices(2)
        defer { all.forEach { $0.remove() } }
        var vault = try #require(await all[0].keys.vault(spaceID: records.space))
        vault.stop = .init(reason: .otherKeyRecord, storedAt: at(150))
        try await all[0].keys.write(vault)
        let change = await cloud.change
        let list = try await all[0].engine.startRemoval(at: at(200))
        #expect(list.fromStop)
        #expect(list.devices.count == 1)
        #expect(await cloud.change == change)
    }
}
