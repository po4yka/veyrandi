import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

/// Each syncing device announces itself in the zone, encrypted like a record. Remove device ends its sync.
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

    @Test func aRemovedDeviceStopsSyncAndLeavesTheList() async throws {
        let (first, second) = try await pair()
        defer { first.remove(); second.remove() }
        let tablet = try #require(try await first.engine.status().devices.first { $0.name == "Synthetic iPad" })
        #expect(tablet.id == second.deviceID)
        try await first.engine.removeDevice(tablet.id, at: records.start.addingTimeInterval(180))
        #expect(try await first.engine.status().devices.map(\.name) == ["Synthetic iPhone"])
        await #expect(throws: NativeSyncError.deviceRemoved) {
            _ = try await second.engine.sync(at: records.start.addingTimeInterval(240))
        }
        #expect(try await second.engine.status() == .off)
        #expect(try await second.book().accounts.count == 1)
    }

    @Test func aDeviceRecordNamesItsLedgerDeviceAndItsSharePerson() async throws {
        let first = try NativeSyncTestDevice(
            space: records.space, cloud: cloud, name: "Synthetic iPhone", participant: "owner-participant")
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        _ = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let status = try await first.engine.status()
        #expect(status.deviceID == first.deviceID)
        #expect(status.authors[first.deviceID] == "owner-participant")
    }

    @Test func aRemovedDeviceCanJoinAgainWithTheKit() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPad")
        defer { first.remove(); second.remove() }
        try await second.engine.join(kit)
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(60))
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(61))
        try await first.engine.removeDevice(second.deviceID, at: records.start.addingTimeInterval(120))
        await #expect(throws: NativeSyncError.deviceRemoved) {
            _ = try await second.engine.sync(at: records.start.addingTimeInterval(180))
        }
        try await second.engine.join(kit)
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(240))
        #expect(try await second.engine.status().enabled)
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(300))
        #expect(try await first.engine.status().devices.map(\.name).contains("Synthetic iPad"))
    }

    /// The removal lands while the removed device syncs, after its download and before its own device record.
    @Test func aRemovalDuringASyncOfTheRemovedDeviceStillStopsIt() async throws {
        let (first, second) = try await pair()
        defer { first.remove(); second.remove() }
        let once = NativeSyncOnce()
        await cloud.observeUpload {
            guard await once.first() else { return }
            try? await first.engine.removeDevice(second.deviceID, at: records.start.addingTimeInterval(170))
        }
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(180))
        #expect(await once.used)
        await #expect(throws: NativeSyncError.deviceRemoved) {
            _ = try await second.engine.sync(at: records.start.addingTimeInterval(240))
        }
        #expect(try await second.engine.status() == .off)
        #expect(try await second.book().accounts.count == 1)
    }

    /// In a shared book another person holds the book key, but iCloud reports that a different account wrote it.
    @Test func aRemovalFromAnotherAccountChangesNothing() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPad")
        defer { first.remove(); second.remove() }
        await cloud.signIn("account-b")
        try await second.engine.join(kit)
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(60))
        await cloud.signIn("account-a")
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(120))
        // Remove device refuses a device of another account, so a changed client writes the removal record itself.
        await #expect(throws: DomainValidationError.invalidValue("sync device")) {
            try await first.engine.removeDevice(second.deviceID, at: records.start.addingTimeInterval(150))
        }
        try await first.engine.writeRemoval(of: second.deviceID, removed: true)
        await cloud.signIn("account-b")
        let status = try await second.engine.sync(at: records.start.addingTimeInterval(180))
        #expect(status.enabled)
        #expect(status.damaged == 1)
    }

    /// Another account first writes over the device record of the victim, so that it is the last writer of both.
    @Test func writingOverADeviceRecordDoesNotLetAnotherAccountRemoveIt() async throws {
        let (first, second) = try await pair()
        let third = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Other person")
        defer { first.remove(); second.remove(); third.remove() }
        let kit = try #require(try await first.engine.recoveryKit())
        await cloud.signIn("account-b")
        try await third.engine.join(kit)
        _ = try await third.engine.sync(at: records.start.addingTimeInterval(150))
        let victim = try #require(
            try await cloud.fetch(spaceID: records.space, after: nil).envelopes.first {
                $0.header.objectID == second.deviceID
            })
        _ = await cloud.upload([victim], spaceID: records.space)
        try await third.engine.writeRemoval(of: second.deviceID, removed: true)
        await cloud.signIn("account-a")
        let status = try await second.engine.sync(at: records.start.addingTimeInterval(180))
        #expect(status.enabled)
        #expect(status.damaged == 1)
    }

    /// Another account of a shared book holds the book key and writes a device record with the identifier of the
    /// iPad. The list of the person keeps the iPad as its own account announced it.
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
                state: other.state, device: .init(id: second.deviceID, name: "Forged", participant: { nil })))
        try await forged.join(kit)
        _ = try await forged.sync(at: records.start.addingTimeInterval(150))
        await cloud.signIn("account-a")
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(180))
        #expect(status.devices.map(\.name) == ["Synthetic iPhone", "Synthetic iPad"])
    }

    @Test func aFreshStateClearsTheRemovalOnItsFirstSync() async throws {
        let (first, second) = try await pair()
        defer { first.remove(); second.remove() }
        try await first.engine.removeDevice(second.deviceID, at: records.start.addingTimeInterval(150))
        await #expect(throws: NativeSyncError.deviceRemoved) {
            _ = try await second.engine.sync(at: records.start.addingTimeInterval(180))
        }
        // As the share-link join does: the key arrives and a fresh state is saved, with no other write.
        let kit = try #require(try await first.engine.recoveryKit())
        let key = try CryptoKitSyncCrypto().open(try #require(await cloud.key), with: kit)
        await second.keys.save(key, kit: kit)
        try await second.state.save(.init(deviceID: second.deviceID), spaceID: records.space)
        #expect(try await second.engine.sync(at: records.start.addingTimeInterval(240)).enabled)
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(300))
        #expect(try await first.engine.status().devices.map(\.name).contains("Synthetic iPad"))
    }

    @Test func thisDeviceCannotRemoveItself() async throws {
        let (first, second) = try await pair()
        defer { first.remove(); second.remove() }
        let own = try #require(try await first.engine.status().deviceID)
        await #expect(throws: DomainValidationError.self) { try await first.engine.removeDevice(own) }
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

/// Runs a test hook one time: the hook itself uploads, and the cloud calls it on every upload.
actor NativeSyncOnce {
    private(set) var used = false
    func first() -> Bool {
        defer { used = true }
        return !used
    }
}
