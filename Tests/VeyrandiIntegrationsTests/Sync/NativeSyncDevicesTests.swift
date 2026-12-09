import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

struct NativeSyncDevicesTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private func pair() async throws -> (NativeSyncTestDevice, NativeSyncTestDevice) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPad")
        try await second.engine.join(kit)
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(60))
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(120))
        return (first, second)
    }

    @Test func everySyncingDeviceIsListedWithItsLastSync() async throws {
        let (first, second) = try await pair()
        defer { first.remove(); second.remove() }
        let status = try await first.engine.status()
        #expect(Set(status.devices.map(\.name)) == ["Synthetic iPhone", "Synthetic iPad"])
        #expect(status.devices.first { $0.id == status.deviceID }?.name == "Synthetic iPhone")
        #expect(status.devices.first { $0.name == "Synthetic iPad" }?.lastSync == records.start.addingTimeInterval(60))
        #expect(status.damaged == 0)
        let fetched = try await cloud.fetch(spaceID: records.space, after: nil).envelopes
        for envelope in fetched { #expect(envelope.sealed.range(of: Data("Synthetic iPad".utf8)) == nil) }
    }

    @Test func aDeviceRecordNamesItsLedgerDeviceAndItsSharePerson() async throws {
        let first = try NativeSyncTestDevice(
            space: records.space, cloud: cloud, name: "Synthetic iPhone", participant: "owner-participant")
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        _ = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let status = try await first.engine.status()
        #expect(try await status.deviceID == first.recordID())
        #expect(status.authors[first.deviceID] == "owner-participant")
        #expect(status.ownParticipant == "owner-participant")
    }

    @Test func aDeviceRecordThatAnotherAccountWroteOverDoesNotReplaceTheDevice() async throws {
        let (first, second) = try await pair()
        let other = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Other person")
        defer { first.remove(); second.remove(); other.remove() }
        let kit = try #require(try await first.engine.recoveryKit())
        await cloud.signIn("account-b")
        let forged = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: other.ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: other.keys,
                state: other.state, device: .init(id: second.deviceID, name: "Forged", participant: { nil })),
            now: Date.init)
        try await forged.join(kit)
        _ = try await forged.sync(at: records.start.addingTimeInterval(150))
        await cloud.signIn("account-a")
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(180))
        #expect(status.devices.map(\.name) == ["Synthetic iPhone", "Synthetic iPad"])
    }

    @Test func theRemovalListDoesNotNameThisDevice() async throws {
        let (first, second) = try await pair()
        defer { first.remove(); second.remove() }
        let list = try await first.engine.startRemoval()
        #expect(try await list.devices.map(\.id) == [second.recordID()])
    }
}

extension NativeSyncDevicesTests {
    @Test func theAuthorOfARecordIsTheDeviceOfTheCommandThatCreatedIt() async throws {
        let device = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { device.remove() }
        try await device.commit(records.setup, at: records.start)
        let event = try records.expense("4")
        try await device.commit([.event(event)], at: records.start.addingTimeInterval(1))
        let book = try await device.book()
        #expect(NativeRecordAuthor.deviceID(of: event.id, in: book) == device.deviceID)
        #expect(NativeRecordAuthor.deviceID(of: .init(), in: book) == nil)
    }
}

actor NativeSyncOnce {
    private(set) var used = false
    func first() -> Bool {
        defer { used = true }
        return !used
    }
}
