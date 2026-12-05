import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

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
    func fetch(spaceID: SpaceID, after token: Data?) async throws
        -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
    {
        try await cloud.fetch(spaceID: spaceID, after: token)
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
        try await second.commit(
            [.event(fromSecond)], expected: secondExpected, at: records.start.addingTimeInterval(20))
        _ = try await second.engine.sync()
        try await first.commit([.event(fromFirst)], expected: firstExpected, at: records.start.addingTimeInterval(10))
        _ = try await first.engine.sync()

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

struct NativeSyncCommitTimeTests {
    @Test func aCommandKeepsItsExactCommitTimeOnAnotherDevice() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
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

struct NativeSyncIdentityTests {
    @Test func aRemoteCommandCannotAcknowledgeDifferentLocalContentWithTheSameIdentity() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove(); second.remove() }
        let command = try await first.commit(records.setup, at: records.start)
        let alternate = try LedgerCommand(
            identity: command.identity, operations: [.account(records.account)], authorDeviceID: command.authorDeviceID)
        let initialRead = try await second.ledger.read(spaceID: records.space)
        _ = try await second.ledger.commit(alternate, expectedBasis: initialRead.basis, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        let before = try await second.book()
        for _ in 0..<2 {
            await #expect(throws: NativeSyncError.operationConflict) { _ = try await second.engine.sync() }
            #expect(try await second.engine.status().waitingCommands == 1)
            #expect(try await second.book() == before)
        }
        #expect(try await first.book().units == [records.unit])
    }

    @Test func aPageOrHeldReceiptCannotHideAnotherCommandWithTheSameIdentity() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let source = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let target = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { source.remove(); target.remove() }
        try await source.commit(records.setup, at: records.start)
        let original = try #require(try await source.ledger.syncCommands(spaceID: records.space).first?.command)
        let changed = NativeSyncCommand(
            operationID: original.operationID, order: original.order, committedAt: original.committedAt,
            payload: Data([1]))
        for (page, held) in [([original, changed], []), ([original], [changed]), ([], [original, changed])] {
            await #expect(throws: NativeSyncError.operationConflict) {
                _ = try await target.ledger.merge(page, held: held, spaceID: records.space)
            }
            #expect(try await target.book().journal.isEmpty)
        }
        _ = try await target.ledger.merge([original, original], held: [], spaceID: records.space)
        #expect(try await target.book().journal.count == 1)
    }
}

private actor RefuseConflictState: NativeSyncStateStore {
    func copyTarget(spaceID: SpaceID) async throws -> NativeCloudCopyTarget? {
        try await disk.copyTarget(spaceID: spaceID)
    }
    func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) async throws {
        try await disk.setCopyTarget(target, spaceID: spaceID)
    }
    let disk: NativeSyncStateDisk
    init(_ disk: NativeSyncStateDisk) { self.disk = disk }
    func read(spaceID: SpaceID) async throws -> NativeSyncState? { try await disk.read(spaceID: spaceID) }
    func save(_ state: NativeSyncState, spaceID: SpaceID) async throws {
        guard state.conflicts.isEmpty else { throw NativeSyncError.transport }
        try await disk.save(state, spaceID: spaceID)
    }
    func remove(spaceID: SpaceID, deletingBook: Bool) async throws {
        try await disk.remove(spaceID: spaceID, deletingBook: deletingBook)
    }
}

extension NativeSyncInterruptedMergeTests {
    @Test func losingLocalEditSurvivesFailureToSaveTheConflict() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove(); second.remove() }
        try await first.commit(records.setup, at: records.start)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        let original = try #require(try await second.book().events.first)
        let (winner, expected) = try records.edit(original, note: "First edit")
        let (loser, _) = try records.edit(original, note: "Second edit")
        try await first.commit([.event(winner)], expected: expected, at: records.start.addingTimeInterval(10))
        let pending = try await second.commit(
            [.event(loser)], expected: expected, at: records.start.addingTimeInterval(20))
        _ = try await first.engine.sync()
        let interrupted = NativeSyncEngine(
            spaceID: records.space,
            services: .init(
                ledger: second.ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: second.keys,
                state: RefuseConflictState(second.state), device: .init(id: second.deviceID)))
        await #expect(throws: NativeSyncError.transport) { try await interrupted.sync() }
        #expect(try await second.book().events.first?.content.note == "First edit")
        let retry = try await second.engine.sync()
        let conflict = try #require(retry.conflicts.first)
        #expect(conflict.operationID == pending.identity.operationID && conflict.origin == .thisDevice)
        #expect(try await second.engine.versions(of: conflict).records.first?.rejected?.content.note == "Second edit")
        #expect(try await first.engine.sync().conflicts.first?.operationID == pending.identity.operationID)
    }
}
