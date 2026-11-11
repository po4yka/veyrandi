import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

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
