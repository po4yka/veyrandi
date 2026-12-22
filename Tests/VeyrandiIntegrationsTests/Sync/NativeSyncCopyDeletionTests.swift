import CloudKit
import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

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

    init() async throws {
        state = NativeSyncStateDisk(root: directory)
        store = NativeSyncCopyDeletionDisk(root: directory)
        service = NativeSyncCopyDeletionService(
            services: .init(transport: cloud, keys: keys, state: state, store: store))
        receipt = try .init(
            operationID: operation, canonicalDigest: Data(repeating: 1, count: 32), deletedSpaceID: space,
            deletedStoreID: UUID(), deletedDirectoryID: nil, replacementSpaceID: nil,
            acceptedAt: Date(timeIntervalSince1970: 1_790_208_000))
        let crypto = CryptoKitSyncCrypto()
        let key = try crypto.seal(crypto.newKey(), epoch: 1, with: crypto.newRecoveryKit(spaceID: space))
        await cloud.restore(key)
        try await state.setCopyTarget(.init(account: "account-a", generation: key.generation), spaceID: space)
    }

    func syncOn() async throws {
        let crypto = CryptoKitSyncCrypto()
        var vault = NativeSyncVault(spaceID: space)
        let address = try #require(URL(string: "https://example.com/share"))
        vault.enterShared(
            [1: try crypto.newKey()],
            from: .init(
                invitationID: UUID(), shareURL: address, replyURL: address,
                secret: try crypto.newRecoveryKit(spaceID: space), ownerKey: Data(), bookName: "Synthetic book",
                role: .editor, expiresAt: Date(timeIntervalSince1970: 1_790_208_000)),
            member: try crypto.newMemberKey())
        try await keys.write(vault)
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
        let harness = try await CopyDeletionHarness()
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
        let harness = try await CopyDeletionHarness()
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
        let harness = try await CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([failure])
        try await harness.begin()
        let refused = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(refused.iCloud == expected)
        #expect(await harness.cloud.hasZone)
        let relaunched = try await NativeSyncCopyDeletionDisk(root: harness.directory).all()
        #expect(relaunched == [refused])
        let retried = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(retried.iCloud == .confirmed)
        #expect(await harness.cloud.deleteRequests == 2)
        #expect(try await harness.service.pending().isEmpty)
    }

    @Test func unavailableAccountIsDeniedWithoutARequest() async throws {
        let harness = try await CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.setAvailable(false)
        try await harness.begin()
        let result = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(result.iCloud == .denied)
        #expect(await harness.cloud.deleteRequests == 0)
    }

    @Test func interruptedRequestReadsAsUnknownAfterRelaunch() async throws {
        let harness = try await CopyDeletionHarness()
        defer { harness.remove() }
        let store = harness.store
        let seen = NativeSyncObservedOutcomes()
        await harness.cloud.observeDelete { await seen.add(try? await store.all().first?.iCloud) }
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        #expect(await seen.values == [.unknown])
    }

    @Test func unknownThatLandedIsConfirmedByACheckWithoutANewRequest() async throws {
        let harness = try await CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.failDeletes([.unknown], landing: true)
        try await harness.begin()
        let unknown = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(unknown.iCloud == .unknown)
        let repeated = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(repeated.iCloud == .unknown)
        #expect(await harness.cloud.deleteRequests == 1)
        let checked = try #require(try await harness.service.checkCloudCopy(harness.receipt))
        #expect(checked.iCloud == .confirmed)
        #expect(await harness.cloud.deleteRequests == 1)
        #expect(try await harness.service.pending().isEmpty)
    }

    @Test func unknownThatDidNotLandBecomesWaitingAndCanRetry() async throws {
        let harness = try await CopyDeletionHarness()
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
        let harness = try await CopyDeletionHarness()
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
        let harness = try await CopyDeletionHarness()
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
        let harness = try await CopyDeletionHarness()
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

    @Test func offlineRequestKeepsTheEnrolledAccountAcrossSignInChanges() async throws {
        let harness = try await CopyDeletionHarness()
        defer { harness.remove() }
        await harness.cloud.setAvailable(false)
        try await harness.begin()
        _ = try await harness.service.deleteCloudCopy(harness.receipt)
        await harness.cloud.signIn("account-b")
        await harness.cloud.setAvailable(true)
        let other = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(other.iCloud == .otherAccount)
        #expect(await harness.cloud.deleteRequests == 0)
        await harness.cloud.signIn("account-a")
        let result = try #require(try await harness.service.deleteCloudCopy(harness.receipt))
        #expect(result.iCloud == .confirmed)
    }

    @Test func enrollmentAndJoinRetainTheSameDeletionTargetAfterTurningOff() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove(); second.remove() }
        let kit = try await first.engine.enable()
        try await second.engine.join(kit)
        let keyRecord = try #require(await cloud.key)
        let expected = NativeCloudCopyTarget(account: "account-a", generation: keyRecord.generation)
        for device in [first, second] {
            try await device.engine.disable()
            #expect(try await device.state.copyTarget(spaceID: records.space) == expected)
            #expect(try await device.state.read(spaceID: records.space) == nil)
        }
    }

    @Test func deletionWithoutAnAccountOrBindingCannotStart() async throws {
        let harness = try await CopyDeletionHarness()
        defer { harness.remove() }
        try await harness.state.setCopyTarget(nil, spaceID: harness.space)
        await harness.cloud.setAvailable(false)
        await #expect(throws: NativeSyncCopyFailure.denied) { try await harness.begin() }
        #expect(try await harness.store.all().isEmpty)
        #expect(await harness.cloud.deleteRequests == 0)
    }

    @Test func aCheckAndARetryAddressOnlyTheOriginalGeneration() async throws {
        for lostReply in [true, false] {
            let harness = try await CopyDeletionHarness()
            defer { harness.remove() }
            await harness.cloud.failDeletes([lostReply ? .unknown : .waiting], landing: lostReply)
            try await harness.begin()
            _ = try await harness.service.deleteCloudCopy(harness.receipt)
            if !lostReply { try await harness.cloud.removeCurrentCopy(spaceID: harness.space) }
            let crypto = CryptoKitSyncCrypto()
            let replacement = try crypto.seal(
                crypto.newKey(), epoch: 1, with: crypto.newRecoveryKit(spaceID: harness.space))
            await harness.cloud.restore(replacement)
            let result =
                lostReply
                ? try await harness.service.checkCloudCopy(harness.receipt)
                : try await harness.service.deleteCloudCopy(harness.receipt)
            #expect(result?.iCloud == .confirmed)
            #expect(await harness.cloud.key == replacement)
            #expect(await harness.cloud.hasZone)
        }
    }

    @Test func diskKeepsTheExactScope() async throws {
        let harness = try await CopyDeletionHarness()
        defer { harness.remove() }
        try await harness.begin()
        let saved = try #require(try await NativeSyncCopyDeletionDisk(root: harness.directory).all().first)
        #expect(
            saved.spaceName == "Synthetic space" && saved.target?.account == "account-a"
                && saved.spaceID == harness.space)
    }

    @Test func receiptOfAnotherSpaceReachesNothing() async throws {
        let harness = try await CopyDeletionHarness()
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
        let harness = try await CopyDeletionHarness()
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
        try await cloud.removeCurrentCopy(spaceID: records.space)
        try await first.commit([.event(try records.expense("9"))], at: records.start.addingTimeInterval(1))
        await #expect(throws: NativeSyncError.stopStored) { _ = try await first.engine.sync() }
        try await first.engine.answerNo()
        await #expect(throws: NativeSyncError.cloudCopyRemoved) { _ = try await first.engine.sync() }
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

    @Test func turnOffDuringFetchLeavesTheBookUnchanged() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove(); second.remove() }
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        let engine = second.engine
        await cloud.observeFetch { try? await engine.disable() }
        await #expect(throws: NativeSyncError.missingKey) { _ = try await second.engine.sync() }
        #expect(try await second.book().journal.isEmpty)
        #expect(try await second.engine.status() == .off)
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
