import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

struct NativeSyncDeviceRecordTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private func pair(participant: String? = nil) async throws -> (
        NativeSyncTestDevice, NativeSyncTestDevice, NativeSyncRecoveryKit
    ) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let second = try NativeSyncTestDevice(
            space: records.space, cloud: cloud, name: "Synthetic iPad", participant: participant)
        try await second.engine.join(kit)
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(60))
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(120))
        return (first, second, kit)
    }

    private struct ForgedRecord: Encodable {
        let publicKey: Data
        let syncID: Data
        let entered: Date?
        let author: UUID
        let name: String
        let lastSync: Date
        let account: String
        let participant: String?
    }

    @Test func deviceRecordWithAnotherKey() async throws {
        let (first, second, kit) = try await pair()
        let other = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPad")
        defer { first.remove(); second.remove(); other.remove() }
        let impostor = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: other.ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: other.keys,
                state: other.state, device: .init(id: second.deviceID, name: "Synthetic iPad", participant: { nil })),
            now: Date.init)
        try await impostor.join(kit)
        _ = try await impostor.sync(at: records.start.addingTimeInterval(300))
        let firstRead = Date()
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(360))
        let tablets = status.devices.filter { $0.name == "Synthetic iPad" }
        #expect(tablets.count == 2)
        #expect(Set(tablets.map(\.syncID)).count == 2)
        let secondID = try await second.recordID()
        let known = try #require(tablets.first { $0.id == secondID })
        let added = try #require(tablets.first { $0.id != known.id })
        #expect(known.firstRead < firstRead)
        #expect(added.firstRead >= firstRead)
        #expect(await first.keys.vault(spaceID: records.space)?.firstRead(of: added.syncID) == added.firstRead)
    }

    private func claimAuthor(of device: NativeSyncTestDevice, kit: NativeSyncRecoveryKit) async throws
        -> NativeSyncTestDevice
    {
        let other = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic editor")
        await cloud.signIn("account-b")
        let impostor = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: other.ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: other.keys,
                state: other.state,
                device: .init(id: device.deviceID, name: "Synthetic editor", participant: { "spoofed-participant" })),
            now: Date.init)
        try await impostor.join(kit)
        _ = try await impostor.sync(at: records.start.addingTimeInterval(300))
        await cloud.signIn("account-a")
        return other
    }

    @Test func anAuthorStaysWithTheAccountThatThisDeviceReadFirst() async throws {
        let (first, second, kit) = try await pair(participant: "tablet-participant")
        let other = try await claimAuthor(of: second, kit: kit)
        defer { first.remove(); second.remove(); other.remove() }
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(360))
        let state = try #require(try await first.state.read(spaceID: records.space))
        #expect(state.holder(of: second.deviceID) == "account-a")
        #expect(status.authors[second.deviceID] == "tablet-participant")
        #expect(!status.authors.values.contains("spoofed-participant"))
        _ = try await first.engine.startRemoval()
        _ = try await first.engine.makeRemoval(removing: [try await second.recordID()], grants: true)
        _ = try await first.engine.completeRemoval()
        await #expect(throws: NativeSyncError.stopStored) {
            _ = try await second.engine.sync(at: records.start.addingTimeInterval(420))
        }
    }

    @Test func aDeviceThatReadsTwoClaimsAtOnceNamesNoParticipant() async throws {
        let (first, second, kit) = try await pair(participant: "tablet-participant")
        let other = try await claimAuthor(of: second, kit: kit)
        let fresh = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic Mac")
        defer { first.remove(); second.remove(); other.remove(); fresh.remove() }
        try await fresh.engine.join(kit)
        let status = try await fresh.engine.sync(at: records.start.addingTimeInterval(360))
        let state = try #require(try await fresh.state.read(spaceID: records.space))
        #expect(state.holder(of: second.deviceID) == nil)
        #expect(status.authors[second.deviceID] == nil)
        #expect(!status.authors.values.contains("spoofed-participant"))
    }

    @Test func deletedDeviceRecord() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        await cloud.deleteRecord(try await second.recordID())
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(240))
        let tablet = try #require(status.devices.first { $0.name == "Synthetic iPad" })
        #expect(tablet.recordDeleted)
        #expect(try await tablet.id == second.recordID())
        #expect(!(try #require(status.devices.first { $0.name == "Synthetic iPhone" })).recordDeleted)
    }

    @Test func removalFromAnotherAccountListsNoDevice() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let editor = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic editor")
        defer { first.remove(); editor.remove() }
        await cloud.signIn("account-b")
        try await editor.engine.join(kit)
        _ = try await editor.engine.sync(at: records.start.addingTimeInterval(60))
        await cloud.signIn("account-a")
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(120))
        #expect(status.enabled)
        #expect(status.devices.map(\.name) == ["Synthetic iPhone"])
        let editorID = try await editor.recordID()
        let editorSyncID = try #require(await editor.keys.grantKey(spaceID: records.space)).syncID
        #expect(try await first.engine.startRemoval().devices.isEmpty)
        _ = try await first.engine.makeRemoval(removing: [editorID], grants: true)
        _ = try await first.engine.completeRemoval()
        let salt = try #require(try await first.state.read(spaceID: records.space)?.salt)
        #expect(await cloud.grant(for: editorSyncID, salt: salt, spaceID: records.space) == nil)
        #expect(try await first.engine.sync(at: records.start.addingTimeInterval(180)).enabled)
        #expect(try await first.keys.key(spaceID: records.space) != nil)
    }

    @Test func deviceRecordWithASyncIDOfAnotherKey() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        let crypto = CryptoKitSyncCrypto()
        let target = try #require(await second.keys.grantKey(spaceID: records.space))
        let forgedKey = try crypto.newGrantKey()
        let body = try JSONEncoder().encode(
            ForgedRecord(
                publicKey: forgedKey.publicKey, syncID: target.syncID.bytes, entered: nil, author: UUID(),
                name: "Forged", lastSync: records.start, account: "digest", participant: nil))
        let key = try #require(try await first.keys.key(spaceID: records.space))
        let envelope = try crypto.seal(
            body,
            header: .init(
                spaceID: records.space, objectID: target.syncID.recordID, epoch: 1,
                format: NativeSyncHeader.deviceFormat),
            key: key)
        let salt = await first.keys.vault(spaceID: records.space)?.lastCopy?.salt
        try await cloud.write(envelope, salt: salt)
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(240))
        #expect(status.damaged == 1)
        #expect(!status.devices.contains { $0.name == "Forged" || $0.publicKey == forgedKey.publicKey })
    }

    @Test func grantKeyAfterAReinstall() async throws {
        let (first, second, kit) = try await pair()
        defer { first.remove(); second.remove() }
        let before = try await second.recordID()
        try await second.state.remove(spaceID: records.space, deletingBook: false)
        try await second.engine.join(kit)
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(240))
        #expect(try await second.recordID() == before)
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(300))
        #expect(status.devices.filter { $0.name == "Synthetic iPad" }.map(\.id) == [before])
    }
}
