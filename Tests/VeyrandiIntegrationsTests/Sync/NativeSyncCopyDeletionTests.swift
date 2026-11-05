import CloudKit
import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

/// A space that one fresh test device deleted. Nothing here touches CloudKit or real data.
private struct CopyDeletionHarness {
    let cloud = NativeSyncTestCloud()
    let keys = NativeSyncTestKeys()
    let directory = FileManager.default.temporaryDirectory.appending(path: "copy-deletion-\(UUID().uuidString)")
    let space = SpaceID()
    let operation = UUID()
    let state: NativeSyncStateDisk
    let store: NativeSyncCopyDeletionDisk
    let service: NativeSyncCopyDeletionService
    let receipt: NativeLocalBookDeletionReceipt

    init() throws {
        state = NativeSyncStateDisk(root: directory)
        store = NativeSyncCopyDeletionDisk(root: directory)
        service = NativeSyncCopyDeletionService(
            services: .init(transport: cloud, keys: keys, state: state, store: store))
        receipt = try .init(
            operationID: operation, canonicalDigest: Data(repeating: 1, count: 32), deletedSpaceID: space,
            deletedStoreID: UUID(), deletedDirectoryID: nil, replacementSpaceID: nil,
            acceptedAt: Date(timeIntervalSince1970: 1_790_208_000))
    }

    func syncOn() async throws {
        let crypto = CryptoKitSyncCrypto()
        try await keys.save(crypto.newKey(), kit: crypto.newRecoveryKit(spaceID: space))
        try await state.save(.init(token: Data([1])), spaceID: space)
    }

    func begin(deleteCloudCopy: Bool = true) async throws {
        _ = try await service.begin(
            operationID: operation, spaceID: space, spaceName: "Synthetic space", deleteCloudCopy: deleteCloudCopy)
    }

    func remove() { try? FileManager.default.removeItem(at: directory) }
}

struct NativeSyncCopyDeletionTests {
    @Test func deletionRemovesTheZoneAndEveryLocalSyncSecret() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        try await harness.syncOn()
        #expect(await harness.service.syncIsOn(spaceID: harness.space))
        try await harness.begin()
        let result = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(result.iCloud == .confirmed && result.localSyncRemoved)
        #expect(await harness.cloud.hasZone == false)
        #expect(await harness.cloud.deleteRequests == 1)
        #expect(try await harness.keys.key(spaceID: harness.space) == nil)
        #expect(try await harness.keys.kit(spaceID: harness.space) == nil)
        #expect(try await harness.state.read(spaceID: harness.space) == nil)
        #expect(try await harness.service.pending().isEmpty)
    }

    @Test func keptCopySendsNothingToICloud() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        try await harness.syncOn()
        try await harness.begin(deleteCloudCopy: false)
        let result = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(result.iCloud == .kept && result.localSyncRemoved)
        #expect(await harness.cloud.deleteRequests == 0)
        #expect(await harness.cloud.hasZone)
        #expect(try await harness.keys.key(spaceID: harness.space) == nil)
        #expect(try await harness.service.pending().isEmpty)
    }

    @Test(arguments: [
        (NativeSyncCopyFailure.waiting, NativeSyncCopyOutcome.waiting),
        (NativeSyncCopyFailure.denied, NativeSyncCopyOutcome.denied),
        (NativeSyncCopyFailure.failed, NativeSyncCopyOutcome.failed),
    ])
    func refusedRequestStaysDurableAndRetrySettlesIt(
        failure: NativeSyncCopyFailure, expected: NativeSyncCopyOutcome
    ) async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([failure])
        try await harness.begin()
        let refused = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(refused.iCloud == expected)
        #expect(await harness.cloud.hasZone)
        // A new launch reads the same scope and outcome from disk.
        let relaunched = try await NativeSyncCopyDeletionDisk(root: harness.directory).all()
        #expect(relaunched == [refused])
        let retried = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(retried.iCloud == .confirmed)
        #expect(await harness.cloud.deleteRequests == 2)
        #expect(try await harness.service.pending().isEmpty)
    }

    @Test func unavailableAccountIsDeniedWithoutARequest() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.setAvailable(false)
        try await harness.begin()
        let result = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(result.iCloud == .denied)
        #expect(await harness.cloud.deleteRequests == 0)
    }

    @Test func interruptedRequestReadsAsUnknownAfterRelaunch() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        let store = harness.store
        let seen = NativeSyncObservedOutcomes()
        await harness.cloud.observeDelete { await seen.add(try? await store.all().first?.iCloud) }
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        #expect(await seen.values == [.unknown])
    }

    @Test func unknownThatLandedIsConfirmedByACheckWithoutANewRequest() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([.unknown], landing: true)
        try await harness.begin()
        let unknown = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(unknown.iCloud == .unknown)
        // A second delete waits for the check; it does not send another request.
        let repeated = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(repeated.iCloud == .unknown)
        #expect(await harness.cloud.deleteRequests == 1)
        let checked = try #require(try await harness.service.checkCloudCopy(harness.receipt))
        #expect(checked.iCloud == .confirmed)
        #expect(await harness.cloud.deleteRequests == 1)
        #expect(try await harness.service.pending().isEmpty)
    }

    @Test func unknownThatDidNotLandBecomesWaitingAndCanRetry() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([.unknown])
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        let checked = try #require(try await harness.service.checkCloudCopy(harness.receipt))
        #expect(checked.iCloud == .waiting)
        #expect(await harness.cloud.hasZone)
        let retried = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(retried.iCloud == .confirmed)
    }

    @Test func failedCheckKeepsTheUnknownOutcome() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([.unknown])
        await harness.cloud.failHolds(.unknown)
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        await #expect(throws: NativeSyncCopyFailure.unknown) {
            _ = try await harness.service.checkCloudCopy(harness.receipt)
        }
        #expect(try await harness.service.pending().map(\.iCloud) == [.unknown])
        #expect(await harness.cloud.deleteRequests == 1)
    }

    @Test func anotherAccountNeverConfirmsTheCopy() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([.waiting])
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        await harness.cloud.signIn("account-b")
        let other = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(other.iCloud == .otherAccount)
        #expect(await harness.cloud.deleteRequests == 1)
        #expect(try await harness.service.pending() == [other])
        await harness.cloud.signIn("account-a")
        let retried = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(retried.iCloud == .confirmed)
    }

    @Test func anotherAccountCannotAnswerACheck() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([.unknown], landing: true)
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        await harness.cloud.signIn("account-b")
        await #expect(throws: NativeSyncCopyFailure.denied) {
            _ = try await harness.service.checkCloudCopy(harness.receipt)
        }
        #expect(try await harness.service.pending().map(\.iCloud) == [.unknown])
    }

    @Test func accountReadOfflineTakesTheFirstAccountThatARequestSees() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.setAvailable(false)
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        await harness.cloud.setAvailable(true)
        let result = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(result.iCloud == .confirmed)
    }

    @Test func diskKeepsTheExactScope() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        try await harness.begin()
        let saved = try #require(try await NativeSyncCopyDeletionDisk(root: harness.directory).all().first)
        #expect(saved.spaceName == "Synthetic space" && saved.account == "account-a" && saved.spaceID == harness.space)
    }

    @Test func receiptOfAnotherSpaceReachesNothing() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        try await harness.syncOn()
        _ = try await harness.service.begin(
            operationID: harness.operation, spaceID: SpaceID(), spaceName: "Synthetic space", deleteCloudCopy: true)
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await harness.service.deleteCloudCopy(harness.receipt)
        }
        #expect(await harness.cloud.deleteRequests == 0)
        #expect(try await harness.keys.key(spaceID: harness.space) != nil)
    }

    @Test func localCleanupRetiresSecretsWithoutReachingICloud() async throws {
        let harness = try CopyDeletionHarness()
        defer { harness.remove() }
        try await harness.syncOn()
        try await harness.begin()
        let result = try #require(try await harness.service.retireLocalSync(harness.receipt))
        #expect(result.iCloud == .waiting && result.localSyncRemoved)
        #expect(await harness.cloud.deleteRequests == 0)
        #expect(try await harness.service.pending() == [result])
    }

    @Test func zoneRemovalLeavesTheOtherDeviceBookAndKeepsItFromComingBack() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        _ = try await first.engine.enable()
        _ = try await first.engine.sync()
        let before = try await first.book()
        try await cloud.deleteCloudCopy(spaceID: records.space)
        try await first.commit([.event(try records.expense("9"))], at: records.start.addingTimeInterval(1))
        await #expect(throws: NativeSyncError.cloudCopyRemoved) { _ = try await first.engine.sync() }
        // The records stay and iCloud stays empty until the person turns sync on again.
        #expect(try await first.book().accounts == before.accounts)
        #expect(try await first.engine.status().waitingCommands == 1)
        #expect(await cloud.key == nil)
        #expect(await cloud.hasZone == false)
        try await first.engine.disable()
        _ = try await first.engine.enable()
        _ = try await first.engine.sync()
        #expect(await cloud.hasZone)
        #expect(await cloud.count == 2)
    }

    @Test func syncInFlightDoesNotBringBackRetiredState() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        _ = try await first.engine.enable()
        let engine = first.engine
        await cloud.observeUpload { try? await engine.disable() }
        await #expect(throws: NativeSyncError.missingKey) { _ = try await first.engine.sync() }
        #expect(try await first.engine.status() == .off)
    }
}

private actor NativeSyncObservedOutcomes {
    private(set) var values: [NativeSyncCopyOutcome?] = []
    func add(_ value: NativeSyncCopyOutcome?) { values.append(value) }
}

#if canImport(CloudKit)
    struct CloudKitCopyDeletionMappingTests {
        @Test(arguments: [
            (CKError.Code.networkUnavailable, NativeSyncCopyFailure.waiting),
            (.serviceUnavailable, .waiting), (.requestRateLimited, .waiting), (.zoneBusy, .waiting),
            (.networkFailure, .unknown), (.serverResponseLost, .unknown), (.operationCancelled, .unknown),
            (.internalError, .unknown),
            (.notAuthenticated, .denied), (.managedAccountRestricted, .denied), (.permissionFailure, .denied),
            (.accountTemporarilyUnavailable, .denied),
            (.quotaExceeded, .failed), (.badDatabase, .failed), (.serverRejectedRequest, .failed),
        ])
        func requestErrors(code: CKError.Code, expected: NativeSyncCopyFailure) {
            #expect(CloudKitSyncTransport.copyFailure(for: CKError(code)) == expected)
        }

        @Test func anErrorOutsideCloudKitIsUnknown() {
            #expect(CloudKitSyncTransport.copyFailure(for: CancellationError()) == .unknown)
        }

        @Test(arguments: [CKError.Code.zoneNotFound, .userDeletedZone, .unknownItem])
        func anAbsentZoneMeansNoCopy(code: CKError.Code) {
            #expect(CloudKitSyncTransport.isAbsent(CKError(code)))
        }

        @Test func aFailedZoneInsideAPartialFailureGivesItsOwnOutcome() {
            let zone = CKRecordZone.ID(zoneName: "book-test", ownerName: CKCurrentUserDefaultName)
            let partial = CKError(
                .partialFailure, userInfo: [CKPartialErrorsByItemIDKey: [zone: CKError(.notAuthenticated)]])
            #expect(CloudKitSyncTransport.copyFailure(for: partial) == .denied)
        }
    }
#endif
