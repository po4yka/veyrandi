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

    @Test func syncOffWhenTheRemovalCannotComplete() async throws {
        let (all, _, pending) = try await resume.interrupted()
        defer { all.forEach { $0.remove() } }
        let newSalt = try #require(pending.newSalt)
        await cloud.failZoneKeyWrites(3)
        await #expect(throws: NativeSyncError.removalNotComplete) { try await all[0].engine.disable() }
        #expect(try await all[0].engine.pendingRemoval() == nil)
        #expect(try await all[0].keys.key(spaceID: space) == nil)
        let vault = try #require(await all[0].keys.vault(spaceID: space))
        #expect(vault.lastCopy?.salt == newSalt)
        #expect(await cloud.zoneSalts(spaceID: space).contains(newSalt))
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
