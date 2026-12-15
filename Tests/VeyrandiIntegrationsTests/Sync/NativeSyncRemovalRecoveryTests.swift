import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncRemovalRecoveryTests {
    let resume: NativeSyncRemovalResumeTests
    var base: NativeSyncRemovalTests { resume.base }
    var cloud: NativeSyncTestCloud { resume.cloud }
    var space: SpaceID { resume.space }

    init() throws { resume = try NativeSyncRemovalResumeTests() }

    @Test(arguments: [false, true])
    func localJoinResolvesAnUncertainRegistryWrite(acceptedBeforeInterruption: Bool) async throws {
        let (all, kit) = try await base.devices(1)
        let joining = try NativeSyncTestDevice(space: space, cloud: cloud)
        defer { all.forEach { $0.remove() }; joining.remove() }
        let owner = try LocalIdentity(displayName: "Synthetic registry owner")
        let currentSpace = SpaceID()
        let root = joining.directory.appending(path: "local-books", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let ledger = root.appending(path: "ledger.sqlite")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: ledger, currentSpaceID: currentSpace, owner: owner,
            commitObserver: { stage in
                let interrupt =
                    acceptedBeforeInterruption ? stage == .afterSaveBeforeAcknowledgement : stage == .beforeSave
                if interrupt { throw LocalJoinInterruption.write }
            })
        let original = try await registry.read()
        if acceptedBeforeInterruption {
            let recovered = try await registry.joinSyncedBook(kit, using: joining.engine, now: Date.init)
            #expect(recovered.selectedSpaceID == space)
            #expect(recovered.books.count == original.books.count + 1)
            #expect(try await joining.engine.status().enabled)
            await #expect(throws: NativeSyncError.bookOnThisDevice) {
                try await registry.joinSyncedBook(kit, using: joining.engine, now: Date.init)
            }
        } else {
            await #expect(throws: LocalJoinInterruption.write) {
                try await registry.joinSyncedBook(kit, using: joining.engine, now: Date.init)
            }
            #expect(try await registry.read() == original)
            #expect(try await joining.engine.status() == .off)
            #expect(try await joining.keys.key(spaceID: space) == nil)
        }
    }

    private enum LocalJoinInterruption: Error { case write }

    @Test func resumedRemovalBindsDeletionToTheNewCopyInTheOriginalAccount() async throws {
        let (all, _) = try await base.devices(2)
        defer { all.forEach { $0.remove() } }
        let device = all[0]
        let engine = device.engine
        _ = try await engine.startRemoval(at: base.at(200))
        _ = try await engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        let folder = device.directory.appending(path: "sync")
        let file = folder.appending(path: space.rawValue.uuidString + ".copy")
        let backup = folder.appending(path: "saved-copy")
        let files = FileManager.default
        try files.moveItem(at: file, to: backup)
        try files.createDirectory(at: file, withIntermediateDirectories: false)
        await #expect(throws: CocoaError.self) { _ = try await engine.completeRemoval() }
        let pending = try #require(try await engine.pendingRemoval())
        #expect(try await base.salt(of: device) == pending.newSalt)
        try files.removeItem(at: file)
        try files.moveItem(at: backup, to: file)
        let service = NativeSyncCopyDeletionService(
            services: .init(
                transport: cloud, keys: device.keys, state: device.state,
                store: NativeSyncCopyDeletionDisk(root: device.directory)))
        for deleteCloudCopy in [false, true] {
            await #expect(throws: NativeSyncCopyFailure.waiting) {
                try await service.begin(
                    operationID: UUID(), spaceID: space, spaceName: "Synthetic book", deleteCloudCopy: deleteCloudCopy)
            }
        }
        #expect(try await service.pending().isEmpty)
        #expect(try await engine.pendingRemoval() == pending)
        await cloud.signIn("account-b")
        await #expect(throws: NativeSyncError.accountUnavailable) { _ = try await engine.sync(at: base.at(250)) }
        #expect(try await engine.pendingRemoval() == pending)
        await cloud.signIn("account-a")
        _ = try await engine.sync(at: base.at(300))
        let target = try #require(try await device.state.copyTarget(spaceID: space))
        #expect(target.generation == pending.made?.account.generation)
        let receipt = try NativeLocalBookDeletionReceipt(
            operationID: UUID(), canonicalDigest: Data(repeating: 1, count: 32), deletedSpaceID: space,
            deletedStoreID: UUID(), deletedDirectoryID: nil, replacementSpaceID: nil, acceptedAt: base.at(400))
        _ = try await service.begin(
            operationID: receipt.operationID, spaceID: space, spaceName: "Synthetic book", deleteCloudCopy: true)
        #expect(try await service.deleteCloudCopy(receipt)?.iCloud == .confirmed)
        #expect(await cloud.zoneSalts(spaceID: space).isEmpty)
    }

    @Test(arguments: [false, true])
    func interruptedJoinBindsDeletionToTheEnteredCopy(syncFirst: Bool) async throws {
        let (all, _) = try await base.devices(3)
        defer { all.forEach { $0.remove() } }
        let device = all[2]
        let (kit, _) = try await base.remove([all[1]], on: all[0])
        let folder = device.directory.appending(path: "sync")
        let file = folder.appending(path: space.rawValue.uuidString + ".copy")
        let backup = folder.appending(path: "saved-copy")
        let files = FileManager.default
        try files.moveItem(at: file, to: backup)
        try files.createDirectory(at: file, withIntermediateDirectories: false)
        await #expect(throws: CocoaError.self) { _ = try await device.engine.enterCopy(.kit(kit.kit)) }
        try files.removeItem(at: file)
        try files.moveItem(at: backup, to: file)
        let generation = try #require(await cloud.key?.generation)
        let target = NativeCloudCopyTarget(account: "account-a", generation: generation)
        #expect(try await device.state.copyTarget(spaceID: space) != target)
        if syncFirst {
            await cloud.signIn("account-b")
            await #expect(throws: NativeSyncError.accountUnavailable) { _ = try await device.engine.sync() }
            #expect(try await device.state.copyTarget(spaceID: space) != target)
            await cloud.signIn("account-a")
            _ = try await device.engine.sync(at: base.at(300))
            #expect(try await device.state.copyTarget(spaceID: space) == target)
        }
        let service = NativeSyncCopyDeletionService(
            services: .init(
                transport: cloud, keys: device.keys, state: device.state,
                store: NativeSyncCopyDeletionDisk(root: device.directory)))
        let receipt = try NativeLocalBookDeletionReceipt(
            operationID: UUID(), canonicalDigest: Data(repeating: 1, count: 32), deletedSpaceID: space,
            deletedStoreID: UUID(), deletedDirectoryID: nil, replacementSpaceID: nil, acceptedAt: base.at(400))
        let deletion = try await service.begin(
            operationID: receipt.operationID, spaceID: space, spaceName: "Synthetic book", deleteCloudCopy: true)
        #expect(deletion.target == target)
        #expect(try await service.deleteCloudCopy(receipt)?.iCloud == .confirmed)
        #expect(await cloud.zoneSalts(spaceID: space).isEmpty)
    }

    @Test func oldZoneThatWasNotDeletedIsDeletedAtTheNextSync() async throws {
        let (all, _) = try await base.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldSalt = try await base.salt(of: all[0])
        _ = try await all[0].engine.startRemoval(at: base.at(200))
        _ = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        await cloud.failZoneDeletes(1)
        await #expect(throws: NativeSyncError.transport) { _ = try await all[0].engine.completeRemoval() }
        let pending = try #require(try await all[0].engine.pendingRemoval())
        let newSalt = try #require(pending.newSalt)
        #expect(try await base.salt(of: all[0]) == newSalt)
        #expect(await cloud.zoneSalts(spaceID: space).contains(oldSalt))
        _ = try await all[0].engine.sync(at: base.at(300))
        #expect(await cloud.zoneSalts(spaceID: space) == [newSalt])
        #expect(try await all[0].engine.pendingRemoval() == nil)
        #expect(await cloud.key == pending.made?.account)
    }

    @Test func newZoneDeletedAfterTheEntryIsMadeAgainBeforeTheOldZoneIsDeleted() async throws {
        let (all, _) = try await base.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldSalt = try await base.salt(of: all[0])
        _ = try await all[0].engine.startRemoval(at: base.at(200))
        _ = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        await cloud.failZoneDeletes(1)
        await #expect(throws: NativeSyncError.transport) { _ = try await all[0].engine.completeRemoval() }
        let pending = try #require(try await all[0].engine.pendingRemoval())
        let newSalt = try #require(pending.newSalt)
        #expect(try await base.salt(of: all[0]) == newSalt)
        try await cloud.deleteZones(salts: [newSalt], spaceID: space)
        _ = try await all[0].engine.sync(at: base.at(300))
        #expect(await cloud.zoneSalts(spaceID: space) == [newSalt])
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space) == .record(try #require(pending.made).zone))
        #expect(!(await cloud.zoneSalts(spaceID: space).contains(oldSalt)))
        #expect(try await all[0].engine.pendingRemoval() == nil)
    }

    @Test func syncTurnsOffAfterTheInterruptedRemovalCompletes() async throws {
        let (all, kit, pending) = try await resume.interrupted()
        defer { all.forEach { $0.remove() } }
        let newSalt = try #require(pending.newSalt)
        await cloud.failZoneKeyWrites(3)
        await #expect(throws: NativeSyncError.removalNotComplete) { try await all[0].engine.disable() }
        #expect(try await all[0].engine.pendingRemoval()?.made == pending.made)
        #expect(await all[0].keys.vault(spaceID: space)?.lastCopy?.salt == pending.oldSalt)
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space) == .noRecord)
        #expect(try await all[0].engine.sync(at: base.at(300)) == .off)
        #expect(try await all[0].engine.pendingRemoval() == nil)
        #expect(try await all[0].keys.key(spaceID: space) == nil)
        let vault = try #require(await all[0].keys.vault(spaceID: space))
        #expect(vault.lastCopy?.salt == newSalt)
        #expect(await cloud.zoneSalts(spaceID: space) == [newSalt])
        try await all[2].engine.join(kit.kit)
        #expect(try await all[2].engine.sync(at: base.at(400)).enabled)
    }

    @Test func aDeviceThatEnteredStaysConfirmedWhenTheRemovalResumes() async throws {
        let (all, kit, pending) = try await resume.interrupted()
        defer { all.forEach { $0.remove() } }
        let made = try #require(pending.made)
        let newSalt = try #require(pending.newSalt)
        let key = try CryptoKitSyncCrypto().open(made.account, epoch: 1, with: kit.kit)
        try await base.confirm(all[2], key: key, salt: newSalt, at: base.at(250))
        _ = try await all[0].engine.sync(at: base.at(300))
        #expect(try await all[0].engine.pendingRemoval() == nil)
        #expect(try await all[0].engine.unconfirmedDevices().isEmpty)
    }
}

extension NativeSyncRemovalRecoveryTests {
    @Test func publicationAfterReviewStillProtectsThePendingRemoval() async throws {
        let (all, _) = try await base.devices(2)
        defer { all.forEach { $0.remove() } }
        let device = all[0]
        let service = NativeSyncCopyDeletionService(
            services: .init(
                transport: cloud, keys: device.keys, state: device.state,
                store: NativeSyncCopyDeletionDisk(root: device.directory)))
        let receipt = try NativeLocalBookDeletionReceipt(
            operationID: UUID(), canonicalDigest: Data(repeating: 1, count: 32), deletedSpaceID: space,
            deletedStoreID: UUID(), deletedDirectoryID: nil, replacementSpaceID: nil, acceptedAt: base.at(400))
        _ = try await service.begin(
            operationID: receipt.operationID, spaceID: space, spaceName: "Synthetic book", deleteCloudCopy: false)
        _ = try await device.engine.startRemoval(at: base.at(200))
        _ = try await device.engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        await cloud.failZoneKeyWrites(1)
        await #expect(throws: NativeSyncError.transport) { _ = try await device.engine.completeRemoval() }
        let pending = try #require(try await device.engine.pendingRemoval())
        #expect(pending.stepSixStarted)
        await #expect(throws: NativeSyncCopyFailure.waiting) { _ = try await service.retireLocalSync(receipt) }
        await #expect(throws: NativeSyncCopyFailure.waiting) { _ = try await service.deleteCloudCopy(receipt) }
        #expect(try await device.engine.pendingRemoval() == pending)
        _ = try await device.engine.sync(at: base.at(300))
        #expect(try await device.engine.pendingRemoval() == nil)
        #expect(try await service.deleteCloudCopy(receipt)?.isSettled == true)
        #expect(await cloud.zoneSalts(spaceID: space) == [try #require(pending.newSalt)])
    }
}
