import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

/// Forwards to the test cloud and fails the upload of a device record while it is told to.
private actor DeviceRecordFailingCloud: NativeSyncTransport {
    private let cloud: NativeSyncTestCloud
    private var failing = true
    init(_ cloud: NativeSyncTestCloud) { self.cloud = cloud }
    func accountAvailable() async -> Bool { await cloud.accountAvailable() }
    func accountIdentity() async -> String? { await cloud.accountIdentity() }
    func keyRecord(spaceID: SpaceID) async -> NativeSyncKeyRecord? { await cloud.keyRecord(spaceID: spaceID) }
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) async throws {
        try await cloud.createKeyRecord(record, spaceID: spaceID)
    }
    func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID> {
        if failing, envelopes.contains(where: { $0.header.format == NativeSyncHeader.deviceFormat }) {
            throw NativeSyncError.transport
        }
        return await cloud.upload(envelopes, spaceID: spaceID)
    }
    func fetch(spaceID: SpaceID, after token: Data?) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
        try await cloud.fetch(spaceID: spaceID, after: token)
    }
    func deleteCloudCopy(spaceID: SpaceID) async throws { try await cloud.deleteCloudCopy(spaceID: spaceID) }
    func holdsCloudCopy(spaceID: SpaceID) async throws -> Bool { try await cloud.holdsCloudCopy(spaceID: spaceID) }
}

/// The merge writes the ledger before the sync state. A sync that fails after the merge must keep the conflict.
struct NativeSyncInterruptedMergeTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    @Test func aSyncThatFailsAfterTheMergeKeepsTheRejectedCommandAsAConflict() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { second.remove() }
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        let original = try #require(try await first.book().events.first)
        let (fromFirst, firstExpected) = try records.edit(original, note: "First device")
        let (fromSecond, secondExpected) = try records.edit(original, note: "Second device")
        // The second device uploads its later edit first, so its change token is already after that command.
        try await second.commit(
            [.event(fromSecond)], expected: secondExpected, at: records.start.addingTimeInterval(20))
        _ = try await second.engine.sync()
        try await first.commit([.event(fromFirst)], expected: firstExpected, at: records.start.addingTimeInterval(10))
        _ = try await first.engine.sync()

        // The next sync of the second device merges the earlier edit, rejects its own, and then fails.
        let interrupted = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: second.ledger, transport: DeviceRecordFailingCloud(cloud), crypto: CryptoKitSyncCrypto(),
                keys: second.keys, state: second.state,
                device: .init(id: second.deviceID, name: "Synthetic device", participant: { nil })))
        await #expect(throws: NativeSyncError.transport) { try await interrupted.sync() }
        #expect(try await second.book().events.first?.content.note == "First device")

        let status = try await second.engine.sync()
        let conflict = try #require(status.conflicts.first, "The rejected edit of this device is still a conflict")
        #expect(conflict.origin == .thisDevice)
        let versions = try await second.engine.versions(of: conflict)
        #expect(versions.records.first?.rejected?.content.note == "Second device")
    }
}

/// The commit time is the first part of the fixed command order, so every device must hold the same value.
struct NativeSyncCommitTimeTests {
    @Test func aCommandKeepsItsExactCommitTimeOnAnotherDevice() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        // An instant that changes on a round trip through the interval since 1970.
        let instant = try #require(
            (1..<64).lazy.map { Date(timeIntervalSinceReferenceDate: 811_900_800 + Double($0) * 0.012_345_7) }
                .first { Date(timeIntervalSince1970: $0.timeIntervalSince1970) != $0 })
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove(); second.remove() }
        try await first.commit(records.setup, at: instant)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        let sent = try await first.ledger.syncCommands(spaceID: records.space).map(\.command.committedAt)
        let received = try await second.ledger.syncCommands(spaceID: records.space).map(\.command.committedAt)
        #expect(sent == [instant])
        #expect(received == sent)
    }
}
