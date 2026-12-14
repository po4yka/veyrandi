import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncRemovalResumeTests {
    let base: NativeSyncRemovalTests
    var cloud: NativeSyncTestCloud { base.cloud }
    var space: SpaceID { base.records.space }

    init() throws { base = try NativeSyncRemovalTests() }

    func interrupted(landing: Bool = false) async throws
        -> ([NativeSyncTestDevice], NativeSyncRemovalKit, NativeSyncPendingRemoval)
    {
        let (all, _) = try await base.devices(3)
        _ = try await all[0].engine.startRemoval(at: base.at(200))
        let kit = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        await cloud.failZoneKeyWrites(1, landing: landing)
        await #expect(throws: NativeSyncError.transport) { _ = try await all[0].engine.completeRemoval() }
        let pending = try #require(try await all[0].engine.pendingRemoval())
        #expect(pending.stepSixStarted)
        return (all, kit, pending)
    }

    func code(_ kit: NativeSyncRemovalKit) -> String { kit.kitCode.characters }

    @Test func interruptedRemoval() async throws {
        let (all, kit, pending) = try await interrupted()
        defer { all.forEach { $0.remove() } }
        let newSalt = try #require(pending.newSalt)
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space) == .noRecord)
        await #expect(throws: NativeSyncError.copyNotOpen) { try await all[2].engine.join(kit.kit) }
        _ = try await all[0].engine.sync(at: base.at(300))
        #expect(try await all[0].engine.pendingRemoval() == nil)
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space).record == pending.made?.zone)
        #expect(await cloud.key == pending.made?.account)
        #expect(try await all[0].keys.kit(spaceID: space) == kit.kit)
        #expect(try await all[0].engine.unconfirmedDevices().map(\.id) == [try await all[2].recordID()])
    }

    @Test func lostReply() async throws {
        let (all, _, pending) = try await interrupted(landing: true)
        defer { all.forEach { $0.remove() } }
        _ = try await all[0].engine.sync(at: base.at(300))
        #expect(try await all[0].engine.pendingRemoval() == nil)
        #expect(await cloud.zoneSalts(spaceID: space) == [try #require(pending.newSalt)])
        #expect(await cloud.key == pending.made?.account)
    }

    @Test func cancelledRemoval() async throws {
        let (all, _) = try await base.devices(2)
        defer { all.forEach { $0.remove() } }
        let account = await cloud.key
        _ = try await all[0].engine.startRemoval(at: base.at(200))
        let kit = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        let newSalt = try #require(try await all[0].engine.pendingRemoval()?.newSalt)
        try await cloud.makeZone(salt: newSalt, spaceID: space)
        try await all[0].engine.cancelRemoval()
        #expect(await cloud.key == account)
        #expect(!(await cloud.zoneSalts(spaceID: space)).contains(newSalt))
        #expect(try await all[0].engine.pendingRemoval() == nil)
        let vault = try #require(await all[0].keys.vault(spaceID: space))
        #expect(vault.held(kitMark: CryptoKitSyncCrypto().kitMark(of: kit.kit)))
        #expect(try await all[0].engine.sync(at: base.at(300)).enabled)
    }

    @Test func disablingBeforePublicationAbandonsTheCopyButPreservesTheCloudBook() async throws {
        let (all, oldKit) = try await base.devices(2)
        defer { all.forEach { $0.remove() } }
        let engine = all[0].engine
        let oldKey = await cloud.key
        let review = try await engine.startRemoval()
        #expect(try await engine.startRemoval().devices == review.devices)
        let discarded = try await engine.makeRemoval(removing: [try await all[1].recordID()], grants: false)
        let newSalt = try #require(try await engine.pendingRemoval()?.newSalt)
        try await cloud.makeZone(salt: newSalt, spaceID: space)
        await #expect(throws: NativeSyncError.removalNotDone) { try await engine.disable() }
        #expect(try await engine.status() == .off)
        #expect(try await engine.pendingRemoval() == nil)
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space) == .noZone)
        #expect(await cloud.key == oldKey)
        await #expect(throws: NativeSyncError.wrongRecoveryKit) { try await engine.join(discarded.kit) }
        try await engine.join(oldKit)
        #expect(try await engine.sync().enabled)
    }

    @Test func noCancelAfterStepSixStarted() async throws {
        let (all, _, _) = try await interrupted()
        defer { all.forEach { $0.remove() } }
        await #expect(throws: NativeSyncError.removalNotComplete) { try await all[0].engine.cancelRemoval() }
        #expect(try await all[0].engine.pendingRemoval() != nil)
    }

    @Test func noDeletionAfterStepSixStarted() async throws {
        let (all, kit, pending) = try await interrupted()
        defer { all.forEach { $0.remove() } }
        try await all[0].engine.disable()
        let newSalt = try #require(pending.newSalt)
        #expect(await cloud.zoneSalts(spaceID: space) == [newSalt])
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space).record == pending.made?.zone)
        #expect(try await all[0].engine.pendingRemoval() == nil)
        let newcomer = try NativeSyncTestDevice(space: space, cloud: cloud, name: "Synthetic newcomer")
        defer { newcomer.remove() }
        try await newcomer.engine.join(kit.kit)
        #expect(try await newcomer.engine.sync(at: base.at(400)).enabled)
    }

    @Test func noDeletionAfterStepSixStartedWhenTheAppIsInstalledAgain() async throws {
        let (all, _, pending) = try await interrupted()
        defer { all.forEach { $0.remove() } }
        try await all[0].state.remove(spaceID: space, deletingBook: false)
        #expect(try await all[0].engine.sync(at: base.at(300)) == .off)
        let newSalt = try #require(pending.newSalt)
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space).record == pending.made?.zone)
        #expect(try await all[0].engine.pendingRemoval() == nil)
    }

    @Test func newZoneDeletedAfterStepSixStarted() async throws {
        let (all, kit, pending) = try await interrupted()
        defer { all.forEach { $0.remove() } }
        let newSalt = try #require(pending.newSalt)
        try await cloud.deleteZones(salts: [newSalt], spaceID: space)
        _ = try await all[0].engine.sync(at: base.at(300))
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: space).record == pending.made?.zone)
        let held = try await all[0].ledger.syncCommands(spaceID: space).count
        #expect(await cloud.count(salt: newSalt) == held)
        #expect(try await all[0].keys.kit(spaceID: space) == kit.kit)
    }

    @Test func removalThatContinuesDuringAStop() async throws {
        let (all, _, pending) = try await interrupted()
        defer { all.forEach { $0.remove() } }
        var vault = try #require(await all[0].keys.vault(spaceID: space))
        vault.storeStop(.otherKeyRecord, at: base.at(250))
        try await all[0].keys.write(vault)
        _ = try await all[0].engine.sync(at: base.at(300))
        #expect(try await all[0].engine.pendingRemoval() == nil)
        #expect(await all[0].keys.vault(spaceID: space)?.stop == nil)
        #expect(await cloud.key == pending.made?.account)
    }

    @Test func deleteEachCopy() async throws {
        let (all, _, _) = try await interrupted()
        defer { all.forEach { $0.remove() } }
        #expect(try await all[0].engine.eachCopy() == 2)
        try await all[0].engine.deleteEachCopy()
        #expect(await cloud.zoneSalts(spaceID: space).isEmpty)
        #expect(try await all[0].engine.pendingRemoval() == nil)
    }

    @Test func pendingRemovalAfterAReinstall() async throws {
        let (all, kit, pending) = try await interrupted(landing: true)
        defer { all.forEach { $0.remove() } }
        try await all[0].state.remove(spaceID: space, deletingBook: false)
        #expect(try await all[0].engine.sync(at: base.at(300)) == .off)
        let newSalt = try #require(pending.newSalt)
        #expect(await cloud.zoneSalts(spaceID: space) == [newSalt])
        #expect(await cloud.key == pending.made?.account)
        try await all[0].engine.join(kit.kit)
        #expect(try await all[0].engine.sync(at: base.at(310)).enabled)
        #expect(try await all[0].state.read(spaceID: space)?.salt == newSalt)
    }

    @Test func pendingRemovalAfterAReinstallBeforeStepSix() async throws {
        let (all, _) = try await base.devices(2)
        defer { all.forEach { $0.remove() } }
        _ = try await all[0].engine.startRemoval(at: base.at(200))
        _ = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        let newSalt = try #require(try await all[0].engine.pendingRemoval()?.newSalt)
        try await cloud.makeZone(salt: newSalt, spaceID: space)
        try await all[0].state.remove(spaceID: space, deletingBook: false)
        await #expect(throws: NativeSyncError.removalNotDone) { _ = try await all[0].engine.sync(at: base.at(300)) }
        #expect(!(await cloud.zoneSalts(spaceID: space)).contains(newSalt))
        #expect(try await all[0].engine.pendingRemoval() == nil)
    }
}

struct NativeSyncChangedRecordTests {
    let base: NativeSyncRemovalTests
    var cloud: NativeSyncTestCloud { base.cloud }
    var space: SpaceID { base.records.space }

    init() throws { base = try NativeSyncRemovalTests() }

    @Test func recordOfNoValueUnderTheNameOfACommand() async throws {
        let (all, _) = try await base.devices(2)
        let newcomer = try NativeSyncTestDevice(space: space, cloud: cloud, name: "Synthetic newcomer")
        defer { (all + [newcomer]).forEach { $0.remove() } }
        let (kit, _) = try await base.remove([all[1]], on: all[0])
        let salt = try await base.salt(of: all[0])
        let operation = try await base.expense(on: all[0], at: 300)
        try await cloud.write(try base.noValue(operation), salt: salt)
        #expect(try await all[0].engine.sync(at: base.at(310)).waitingCommands == 0)
        try await newcomer.engine.join(kit.kit)
        _ = try await newcomer.engine.sync(at: base.at(320))
        #expect(try await newcomer.book().events == all[0].book().events)
    }

    @Test func recordOfNoValueThatAnotherDeviceReplacesThreeTimes() async throws {
        let (all, _) = try await base.devices(1)
        defer { all.forEach { $0.remove() } }
        let salt = try await base.salt(of: all[0])
        let operation = try await base.expense(on: all[0], at: 300)
        try await cloud.write(try base.noValue(operation), salt: salt)
        await cloud.interfereWithReplace(3)
        let status = try await all[0].engine.sync(at: base.at(310))
        #expect(status.waitingCommands == 1)
        #expect(status.contested == 1)
        let next = try await all[0].engine.sync(at: base.at(320))
        #expect(next.waitingCommands == 0 && next.contested == 0)
    }

    @Test func commandSaveThatReportsAChangedRecord() async throws {
        let (all, _) = try await base.devices(1)
        defer { all.forEach { $0.remove() } }
        let salt = try await base.salt(of: all[0])
        let operation = try await base.expense(on: all[0], at: 300)
        try await cloud.write(try base.noValue(operation), salt: salt)
        let result = try await cloud.upload(
            [try base.noValue(operation)], salt: salt, spaceID: space)
        #expect(result.changed == [operation] && result.written.isEmpty)
        #expect(try await all[0].engine.sync(at: base.at(310)).waitingCommands == 0)
        let stored = try #require(await cloud.stored(operation, salt: salt, spaceID: space)?.envelope)
        let key = try #require(try await all[0].keys.key(spaceID: space))
        #expect(throws: Never.self) { try CryptoKitSyncCrypto().open(stored, key: key) }
    }

    @Test func deletedCommandRecord() async throws {
        let (all, _) = try await base.devices(2)
        defer { all.forEach { $0.remove() } }
        let salt = try await base.salt(of: all[0])
        let operation = try await base.expense(on: all[0], at: 300)
        _ = try await all[0].engine.sync(at: base.at(310))
        _ = try await all[1].engine.sync(at: base.at(320))
        await cloud.deleteRecord(operation)
        #expect(await cloud.stored(operation, salt: salt, spaceID: space) == nil)
        _ = try await all[1].engine.sync(at: base.at(330))
        #expect(await cloud.stored(operation, salt: salt, spaceID: space) != nil)
    }

    @Test func aRecordThatIsReplacedAfterTheUploadIsUploadedAgainAtTheNextDownload() async throws {
        let (all, _) = try await base.devices(1)
        defer { all.forEach { $0.remove() } }
        let salt = try await base.salt(of: all[0])
        let operation = try await base.expense(on: all[0], at: 300)
        _ = try await all[0].engine.sync(at: base.at(310))
        try await cloud.write(try base.noValue(operation), salt: salt)
        let status = try await all[0].engine.sync(at: base.at(320))
        #expect(status.waitingCommands == 0 && status.damaged == 0)
        let stored = try #require(await cloud.stored(operation, salt: salt, spaceID: space)?.envelope)
        let key = try #require(try await all[0].keys.key(spaceID: space))
        #expect(throws: Never.self) { try CryptoKitSyncCrypto().open(stored, key: key) }
    }
}
