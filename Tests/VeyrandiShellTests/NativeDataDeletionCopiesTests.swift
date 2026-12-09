import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

import VeyrandiUI

private actor CopiesCloud: NativeSyncTransport {
    private(set) var deleteRequests = 0
    private var failures: [NativeSyncCopyFailure] = []
    private var holdsCopy = true
    func fail(_ values: [NativeSyncCopyFailure]) { failures = values }
    func accountAvailable() -> Bool { true }
    func accountIdentity() -> String? { "synthetic" }
    func accountKeyRecord(spaceID: SpaceID) -> NativeSyncAccountRecord? {
        .init(key: .init(salt: Data(repeating: 1, count: 32), sealed: Data([1])), phase: .active, version: Data())
    }
    func saveAccountKeyRecord(
        _ key: NativeSyncKeyRecord, phase: NativeSyncPhase, over read: NativeSyncAccountRecord?, spaceID: SpaceID
    ) {}
    func zoneSalts(spaceID: SpaceID) -> [Data] { [] }
    func makeZone(salt: Data, spaceID: SpaceID) {}
    func zoneKeyRecord(salt: Data, spaceID: SpaceID) -> NativeSyncZoneRead { .noZone }
    func writeZoneKeyRecord(_ record: NativeSyncZoneKeyRecord, spaceID: SpaceID) {}
    func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) -> NativeSyncGrant? { nil }
    func deleteZones(salts: [Data], spaceID: SpaceID) {}
    func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) {}
    func upload(_ envelopes: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) -> NativeSyncUpload {
        .init(written: [])
    }
    func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) -> NativeSyncStored? { nil }
    func replace(_ envelope: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID)
        -> Bool
    { false }
    func fetch(
        salt: Data?, spaceID: SpaceID, after token: Data?
    ) -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?) {
        ([], [], nil)
    }
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) throws {
        deleteRequests += 1
        if !failures.isEmpty {
            let failure = failures.removeFirst()
            if failure == .unknown { holdsCopy = false }
            throw failure
        }
        holdsCopy = false
    }
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) -> Bool {
        holdsCopy
    }
}

private actor CopiesKeys: NativeSyncKeyStore {
    func vault(spaceID: SpaceID) -> NativeSyncVault? { nil }
    func write(_ vault: NativeSyncVault) {}
    func removeVault(spaceID: SpaceID) {}
    func grantKey(spaceID: SpaceID) -> NativeSyncGrantKey? { nil }
    func saveGrantKey(_ key: NativeSyncGrantKey, spaceID: SpaceID) {}
    func removeGrantKey(spaceID: SpaceID) {}
    func pendingRemoval(spaceID: SpaceID) -> NativeSyncPendingRemoval? { nil }
    func savePendingRemoval(_ removal: NativeSyncPendingRemoval, spaceID: SpaceID) {}
    func removePendingRemoval(spaceID: SpaceID) {}
}

private actor CopiesState: NativeSyncStateStore {
    private var targets: [SpaceID: NativeCloudCopyTarget] = [:]
    func copyTarget(spaceID: SpaceID) -> NativeCloudCopyTarget? { targets[spaceID] }
    func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) { targets[spaceID] = target }
    private var syncing: Set<SpaceID> = []
    func turnOn(_ spaceID: SpaceID) { syncing.insert(spaceID) }
    func read(spaceID: SpaceID) -> NativeSyncState? { syncing.contains(spaceID) ? .init() : nil }
    func save(_ state: NativeSyncState, spaceID: SpaceID) { syncing.insert(spaceID) }
    func remove(spaceID: SpaceID, deletingBook: Bool) { syncing.remove(spaceID) }
}

private actor CopiesStore: NativeSyncCopyDeletionStore {
    private var values: [UUID: NativeSyncCopyDeletion] = [:]
    var refuseSave = false
    private var refuseRead = false
    func refuse() { refuseSave = true }
    func refuseReading() { refuseRead = true }
    func all() throws -> [NativeSyncCopyDeletion] {
        if refuseRead { throw ExportPresentationFailure.unavailable }
        return values.values.sorted { $0.operationID.uuidString < $1.operationID.uuidString }
    }
    func save(_ deletion: NativeSyncCopyDeletion) throws {
        if refuseSave { throw ExportPresentationFailure.unavailable }
        values[deletion.operationID] = deletion
    }
    func remove(operationID: UUID) { values[operationID] = nil }
}

@MainActor
private struct CopiesHarness {
    let fixture: ExportPresentationFixture
    let registry: DeletionPresentationStore
    let cloud = CopiesCloud()
    let state = CopiesState()
    let copies = CopiesStore()

    init() throws {
        fixture = try ExportPresentationFixture()
        registry = DeletionPresentationStore(registry: fixture.registry)
    }

    func session() -> NativeDataDeletionSession {
        let repository = fixture.repository
        return NativeDataDeletionSession(
            services: .init(
                registry: registry, cleanup: registry,
                source: { space in try await repository.read(spaceID: space) },
                copies: .init(
                    services: .init(transport: cloud, keys: CopiesKeys(), state: state, store: copies))),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
    }

    func reviewed(syncOn: Bool = true) async throws -> NativeDataDeletionSession {
        let current = await fixture.registry.read()
        if syncOn, let selected = current.selectedSpaceID { await state.turnOn(selected) }
        let session = session()
        await session.load()
        await session.prepare(replacementSpaceID: nil)
        _ = try #require(session.review)
        return session
    }
}

@MainActor
struct NativeDataDeletionCopiesTests {
    @Test("The review proposes iCloud deletion only when sync is on, and the person can keep the copy")
    func reviewScopeFollowsSync() async throws {
        let syncing = try await CopiesHarness().reviewed()
        #expect(syncing.deletesCloudCopy && syncing.canReachCloudCopy)
        let local = try await CopiesHarness().reviewed(syncOn: false)
        #expect(!local.deletesCloudCopy)
    }

    @Test("A kept copy sends nothing to iCloud and reports the kept outcome")
    func keptCopyStaysInICloud() async throws {
        let harness = try CopiesHarness()
        let session = try await harness.reviewed()
        session.deletesCloudCopy = false
        #expect(await session.accept())
        #expect(session.copyResult?.iCloud == .kept)
        #expect(await harness.cloud.deleteRequests == 0)
        #expect(session.pendingCopies.isEmpty)
    }

    @Test("Deletion reaches iCloud only after the local receipt and reports the confirmed copy")
    func acceptedDeletionConfirmsICloud() async throws {
        let harness = try CopiesHarness()
        let session = try await harness.reviewed()
        #expect(await session.accept())
        #expect(session.accepted != nil && session.copyResult?.iCloud == .confirmed)
        #expect(await harness.cloud.deleteRequests == 1)
        #expect(session.pendingCopies.isEmpty)
    }

    @Test("A scope that cannot be saved stops the deletion before dispatch")
    func unsavedScopeBlocksDispatch() async throws {
        let harness = try CopiesHarness()
        let session = try await harness.reviewed()
        await harness.copies.refuse()
        #expect(await !session.accept())
        #expect(await harness.registry.dispatches == 0)
        #expect(await harness.cloud.deleteRequests == 0)
        #expect(!session.unknown && session.accepted == nil)
    }

    @Test("An unknown local deletion reaches iCloud only after its original receipt is found")
    func unknownLocalResultWaitsForReceipt() async throws {
        let harness = try CopiesHarness()
        let session = try await harness.reviewed()
        await harness.registry.configure(deferred: false, lostAcknowledgement: true)
        #expect(await !session.accept())
        #expect(session.unknown)
        #expect(await harness.cloud.deleteRequests == 0)
        await session.checkOriginalResult()
        #expect(session.accepted != nil && session.copyResult?.iCloud == .confirmed)
        #expect(await harness.cloud.deleteRequests == 1)
    }

    @Test("An unknown iCloud result is checked by reading, without a second delete request")
    func unknownICloudResultIsChecked() async throws {
        let harness = try CopiesHarness()
        let session = try await harness.reviewed()
        await harness.cloud.fail([.unknown])
        #expect(await session.accept())
        let operation = try #require(session.copyResult?.operationID)
        #expect(session.copyResult?.iCloud == .unknown)
        #expect(session.pendingCopies.map(\.iCloud) == [.unknown])
        await session.checkCloudCopy(operationID: operation)
        #expect(session.copyResult?.iCloud == .confirmed)
        #expect(session.pendingCopies.isEmpty)
        #expect(await harness.cloud.deleteRequests == 1)
    }

    @Test("After a relaunch a pending copy stays visible and only an explicit retry reaches iCloud")
    func pendingCopySurvivesRelaunch() async throws {
        let harness = try CopiesHarness()
        let session = try await harness.reviewed()
        await harness.cloud.fail([.waiting])
        #expect(await session.accept())
        let operation = try #require(session.copyResult?.operationID)
        let relaunched = harness.session()
        await relaunched.load()
        #expect(relaunched.pendingCopies.map(\.operationID) == [operation])
        #expect(relaunched.pendingCopies.map(\.iCloud) == [.waiting])
        #expect(await harness.cloud.deleteRequests == 1)
        await relaunched.retryCloudCopy(operationID: operation)
        #expect(relaunched.copyResult?.iCloud == .confirmed)
        #expect(relaunched.pendingCopies.isEmpty)
    }

    @Test("A cloud copy retry that cannot read its scopes fails and shows no pending copy")
    func unreadableScopesFailTheRetry() async throws {
        let harness = try CopiesHarness()
        let session = try await harness.reviewed()
        await harness.cloud.fail([.waiting])
        #expect(await session.accept())
        let operation = try #require(session.copyResult?.operationID)
        await harness.copies.refuseReading()
        await session.retryCloudCopy(operationID: operation)
        #expect(session.failed)
        #expect(await harness.cloud.deleteRequests == 1)
    }

    @Test("A saved scope without a local receipt is dropped and reaches nothing")
    func orphanScopeIsDropped() async throws {
        let harness = try CopiesHarness()
        let original = UUID()
        try await harness.copies.save(
            .init(
                operationID: original, spaceID: SpaceID(), spaceName: "Synthetic", target: nil, iCloud: .waiting,
                localSyncRemoved: false))
        let session = harness.session()
        await session.load()
        #expect(session.pendingCopies.isEmpty)
        #expect(await harness.cloud.deleteRequests == 0)
    }

    @Test("A retry cannot reach iCloud while this device holds the space again")
    func retryNeedsTheSpaceGone() async throws {
        let harness = try CopiesHarness()
        let original = await harness.fixture.registry.read()
        let session = try await harness.reviewed()
        await harness.cloud.fail([.waiting])
        #expect(await session.accept())
        let operation = try #require(session.copyResult?.operationID)
        await harness.fixture.registry.publish(original)
        await session.retryCloudCopy(operationID: operation)
        #expect(session.failed)
        #expect(await harness.cloud.deleteRequests == 1)
    }

    @Test("A space joined again keeps its sync state, and its old record reaches nothing")
    func rejoinedSpaceDropsTheOldRecord() async throws {
        let harness = try CopiesHarness()
        let original = await harness.fixture.registry.read()
        let selected = try #require(original.selectedSpaceID)
        let session = try await harness.reviewed()
        await harness.cloud.fail([.waiting])
        #expect(await session.accept())
        await harness.fixture.registry.publish(original)
        await harness.state.turnOn(selected)
        let relaunched = harness.session()
        await relaunched.load()
        #expect(relaunched.pendingCopies.isEmpty)
        #expect(await harness.state.read(spaceID: selected) != nil)
        #expect(await harness.cloud.deleteRequests == 1)
    }

    @Test("A session without sync stores keeps the local statement and reaches nothing")
    func exampleBookStaysLocal() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in try await fixture.repository.read(spaceID: space) }),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        #expect(!session.canReachCloudCopy && !session.deletesCloudCopy)
        #expect(await session.accept())
        #expect(session.copyResult == nil)
    }
}
