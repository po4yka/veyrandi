import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncKeyAndRemovalTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private func pair() async throws -> (NativeSyncTestDevice, NativeSyncTestDevice, NativeSyncRecoveryKit) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPad")
        try await second.engine.join(kit)
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(60))
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(120))
        return (first, second, kit)
    }

    @Test func missingCloudRecoveryKeyPreservesTheQueueUntilTheKeyReturns() async throws {
        let (owner, second, _) = try await pair()
        defer { owner.remove(); second.remove() }
        try await owner.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(150))
        let key = try #require(await cloud.key)
        let saved = try await owner.state.read(spaceID: records.space)
        let change = await cloud.change
        await cloud.setRecoveryRecord(nil)
        await #expect(throws: NativeSyncError.cloudRecoveryKeyUnavailable) { _ = try await owner.engine.sync() }
        await #expect(throws: NativeSyncError.cloudRecoveryKeyUnavailable) {
            try await owner.engine.removeDevice(try await second.recordID())
        }
        let status = try await owner.engine.status()
        #expect(NativeSyncBanner(status: status, failure: .cloudRecoveryKeyUnavailable) == .cloudKeyUnavailable)
        #expect(status.waitingCommands == 1)
        #expect(try await owner.state.read(spaceID: records.space) == saved)
        #expect(await cloud.change == change)
        await cloud.setRecoveryRecord(key)
        #expect(try await owner.engine.sync().waitingCommands == 0)
        _ = try await second.engine.sync()
        #expect(try await second.book().events == owner.book().events)
    }

    @Test func aRecoveryRecordAloneDoesNotMeanTheDataZoneSurvived() async throws {
        let (owner, second, _) = try await pair()
        defer { owner.remove(); second.remove() }
        await cloud.removeDataZone()
        let target = try #require(try await owner.state.copyTarget(spaceID: records.space))
        #expect(try await cloud.holdsCloudCopy(spaceID: records.space, target: target, includingRecoveryKey: true))
        await #expect(throws: NativeSyncError.cloudCopyRemoved) { _ = try await owner.engine.sync() }
    }

    @Test func aDeviceWithTheKeyOfADeletedCopyUploadsNothingIntoTheNewCopy() async throws {
        let (first, second, kit) = try await pair()
        let third = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic Mac")
        defer { first.remove(); second.remove(); third.remove() }
        try await third.engine.join(kit)
        _ = try await third.engine.sync(at: records.start.addingTimeInterval(180))
        try await third.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(200))

        try await second.engine.disable()
        try await cloud.removeCurrentCopy(spaceID: records.space)
        _ = try await second.engine.enable()
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(240))
        let held = await cloud.count

        await #expect(throws: NativeSyncError.keyReplaced) {
            _ = try await third.engine.sync(at: records.start.addingTimeInterval(300))
        }
        #expect(await cloud.count == held, "No record under the old key enters the new zone")
        let status = try await third.engine.status()
        #expect(status.enabled)
        #expect(status.waitingCommands == 1, "The command of this device still waits")
        #expect(try await second.engine.sync(at: records.start.addingTimeInterval(360)).damaged == 0)
    }

    @Test func aRecordWithoutItsKeyHoldsTheChangeTokenForThreeSyncsOnly() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        let key = try CryptoKitSyncCrypto().newKey()
        try await first.keys.saveEpochKey(key, epoch: 7, spaceID: records.space)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(200))
        _ = try await first.engine.sync(at: records.start.addingTimeInterval(240))
        let before = try #require(try await second.state.read(spaceID: records.space)).token

        for round in 1...3 {
            let status = try await second.engine.sync(at: records.start.addingTimeInterval(300 + Double(round)))
            #expect(status.damaged > 0)
            #expect(try await second.state.read(spaceID: records.space)?.token == before, "sync \(round) waits")
        }
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(310))
        let moved = try #require(try await second.state.read(spaceID: records.space)).token
        #expect(moved != before, "The token moves on")
        _ = try await second.engine.sync(at: records.start.addingTimeInterval(311))
        #expect(try await second.state.read(spaceID: records.space)?.token != moved, "It does not wait again")
        #expect(try await second.book().events.isEmpty)

        try await second.keys.saveEpochKey(key, epoch: 7, spaceID: records.space)
        let status = try await second.engine.sync(at: records.start.addingTimeInterval(320))
        #expect(try await second.book().events.count == 1)
        #expect(status.damaged == 0)
    }

    @Test func aDeviceOfAnotherAccountIsNotRemoved() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        var state = try #require(try await first.state.read(spaceID: records.space))
        let foreign = NativeSyncDevice(
            publicKey: Data(repeating: 7, count: 32), author: UUID(), name: "Synthetic member phone",
            lastSync: records.start, account: "another-account-digest", owner: "account-b")
        state.devices.append(foreign)
        try await first.state.save(state, spaceID: records.space)
        let before = try await cloud.fetch(spaceID: records.space, after: nil).envelopes.count

        await #expect(throws: DomainValidationError.invalidValue("sync device")) {
            try await first.engine.removeDevice(foreign.id, at: records.start.addingTimeInterval(180))
        }
        #expect(try await cloud.fetch(spaceID: records.space, after: nil).envelopes.count == before)
        let listed = try #require(try await first.state.read(spaceID: records.space)).devices
        #expect(listed.first { $0.id == foreign.id }?.removed == false)
    }

    @Test func aRemovedDeviceUploadsNoWaitingCommand() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        try await second.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(150))
        try await first.engine.removeDevice(try await second.recordID(), at: records.start.addingTimeInterval(180))
        let held = await cloud.count

        await #expect(throws: NativeSyncError.deviceRemoved) {
            _ = try await second.engine.sync(at: records.start.addingTimeInterval(240))
        }
        #expect(await cloud.count == held, "The removed device reads its removal before it uploads")
        #expect(try await second.book().events.count == 1, "Its records stay on the device")
    }
}

private actor CancelAfterFirstBatch: NativeSyncTransport {
    private let cloud: NativeSyncTestCloud
    private var batches = 0
    init(_ cloud: NativeSyncTestCloud) { self.cloud = cloud }

    func accountAvailable() async throws -> Bool { await cloud.accountAvailable() }
    func accountIdentity() async throws -> String? { await cloud.accountIdentity() }
    func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord? { await cloud.keyRecord(spaceID: spaceID) }
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) async throws {
        try await cloud.createKeyRecord(record, spaceID: spaceID)
    }
    func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID> {
        try Task.checkCancellation()
        let acknowledged = await cloud.upload(envelopes, spaceID: spaceID)
        if envelopes.contains(where: { $0.header.format == NativeSyncHeader.format }) {
            batches += 1
            if batches == 1 { withUnsafeCurrentTask { $0?.cancel() } }
        }
        return acknowledged
    }
    func fetch(spaceID: SpaceID, after token: Data?) async throws
        -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
    {
        try Task.checkCancellation()
        return try await cloud.fetch(spaceID: spaceID, after: token)
    }
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws {
        try await cloud.deleteCloudCopy(spaceID: spaceID, target: target)
    }
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) async throws
        -> Bool
    {
        try await cloud.holdsCloudCopy(spaceID: spaceID, target: target, includingRecoveryKey: includingRecoveryKey)
    }
}

struct NativeSyncUploadCancellationTests {
    @Test func aSyncCancelledBetweenTwoBatchesKeepsTheFirstBatchAndLaterUploadsOnlyTheRest() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let device = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { device.remove() }
        try await device.commit(records.setup, at: records.start)
        _ = try await device.engine.enable()
        _ = try await device.engine.sync(at: records.start)
        for index in 1...104 {
            try await device.commit(
                [.event(try records.expense("1.00"))], at: records.start.addingTimeInterval(Double(index)))
        }
        let cancelling = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: device.ledger, transport: CancelAfterFirstBatch(cloud), crypto: CryptoKitSyncCrypto(),
                keys: device.keys, state: device.state,
                device: .init(id: device.deviceID, name: "Synthetic device", participant: { nil })))
        let sync = Task { try await cancelling.sync(at: records.start.addingTimeInterval(200)) }
        await #expect(throws: CancellationError.self) { _ = try await sync.value }
        #expect(await cloud.count == 101, "The first batch is in iCloud")
        #expect(try await device.engine.status().waitingCommands == 4, "The acknowledged batch does not wait")

        let status = try await device.engine.sync(at: records.start.addingTimeInterval(300))
        #expect(status.waitingCommands == 0)
        #expect(await cloud.count == 105)
        #expect(try await device.book().events.count == 104)
    }
}
