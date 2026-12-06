import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncStopTests {
    let scene: NativeSyncCopyScene

    init() throws { scene = try NativeSyncCopyScene() }

    var space: SpaceID { scene.space }
    var cloud: NativeSyncTestCloud { scene.cloud }

    func foreignRecord() throws -> NativeSyncKeyRecord {
        try scene.crypto.seal(
            try scene.crypto.newKey(), epoch: 1, with: try scene.crypto.newRecoveryKit(spaceID: space))
    }

    func restoreOldCopy(_ removed: NativeSyncTestDevice, record: NativeSyncKeyRecord) async throws {
        let zone = try await scene.lastZone(of: removed)
        await cloud.setRecoveryRecord(record)
        await cloud.setZone(zone.salt, key: zone)
    }

    @Test func zoneKeyRecordDeleted() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        try await scene.remove([all[1]], on: all[0])
        let salt = try await scene.salt(of: all[0])
        await cloud.removeZoneKey(salt: salt)
        #expect(try await all[0].engine.sync(at: scene.at(300)).notices.contains(.zoneKeyRecordMissing))
        try await all[0].engine.writeKeyRecords()
        #expect(await cloud.zoneKeyRecord(salt: salt, spaceID: space).record == (try await scene.lastZone(of: all[0])))
        #expect(try await all[0].engine.sync(at: scene.at(310)).notices.isEmpty)
    }

    @Test func grantOfALaterRemoval() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldRecord = try #require(await cloud.key)
        try await scene.remove([all[1]], on: all[0])
        try await restoreOldCopy(all[1], record: oldRecord)
        _ = try await all[2].commit([.event(try scene.records.expense("4.20"))], at: scene.at(250))
        let change = await cloud.change
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(300)) }
        #expect(try await all[2].engine.question()?.laterGrant == true)
        #expect(await cloud.change == change)
    }

    @Test func grantThatThePersonRefused() async throws {
        let (all, oldKit) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldSalt = try await scene.salt(of: all[2])
        _ = try await scene.makeCopy(parents: [(oldSalt, oldKit)], grants: [all[2]])
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(300)) }
        #expect(try await all[2].engine.question()?.laterGrant == true)
        try await all[2].engine.answerNo()
        #expect(try await all[2].engine.sync(at: scene.at(310)).enabled)
        #expect(try await all[2].engine.sync(at: scene.at(320)).enabled)
        #expect(try await scene.salt(of: all[2]) == oldSalt)
    }

    @Test func refusedZoneThatChanges() async throws {
        let (all, oldKit) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let oldSalt = try await scene.salt(of: all[1])
        let later = try await scene.makeCopy(parents: [(oldSalt, oldKit)], grants: [all[1]])
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[1].engine.sync(at: scene.at(300)) }
        try await all[1].engine.answerNo()
        #expect(try await all[1].engine.sync(at: scene.at(310)).enabled)
        try await scene.grant(later.kit, to: all[1], salt: later.salt)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[1].engine.sync(at: scene.at(320)) }
        #expect(try await all[1].engine.question()?.laterGrant == true)
    }

    @Test func saveThatFailsAfterTheAnswerNo() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let foreign = try foreignRecord()
        await cloud.setRecoveryRecord(foreign)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[1].engine.sync(at: scene.at(300)) }
        await cloud.changeKeyRecordBeforeSaves(1)
        try await all[1].engine.answerNo()
        #expect(try await all[1].engine.question() == nil)
        let status = try await all[1].engine.sync(at: scene.at(310))
        #expect(status.notices.contains(.keyRecordNotWritten))
        #expect(status.notices.contains(.refusedKeyRecord))
        #expect(await cloud.key == foreign)
        #expect(try await all[1].engine.sync(at: scene.at(320)).enabled)
    }

    @Test func countOfStops() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        for round in 1...3 {
            await cloud.setRecoveryRecord(try foreignRecord())
            await #expect(throws: NativeSyncError.stopStored) {
                _ = try await all[0].engine.sync(at: scene.at(300 + Double(round)))
            }
            let question = try #require(try await all[0].engine.question())
            #expect(question.stops == round)
            #expect(question.reason == .otherKeyRecord)
            #expect(question.entered == (await all[0].keys.vault(spaceID: space)?.lastCopy?.entered))
            if round < 3 { try await all[0].engine.answerNo() }
        }
    }

    @Test func keyRecordInTheRetiredPhase() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let record = try #require(await cloud.key)
        await cloud.setRecoveryRecord(record, phase: .retired)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        #expect(try await all[0].engine.question()?.reason == .retired)
    }

    @Test func copyDeletedAndTurnedOnAgain() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        try await cloud.removeCurrentCopy(spaceID: space)
        try await all[0].engine.disable()
        _ = try await all[0].engine.enable()
        _ = try await all[0].engine.sync(at: scene.at(200))
        _ = try await all[1].commit([.event(try scene.records.expense("4.20"))], at: scene.at(250))
        let change = await cloud.change
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[1].engine.sync(at: scene.at(300)) }
        #expect(await cloud.change == change)
        #expect(try await all[1].engine.status().waitingCommands == 1)
    }

    @Test func copyReplacedByARemovedDevice() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        #expect(try await all[2].engine.enterCopy(.code(kit.kitCode.text)) == .entered)
        let salt = try await scene.salt(of: all[2])
        let other = try await scene.makeCopy(grants: [all[2]])
        await cloud.setRecoveryRecord(try scene.crypto.seal(try scene.crypto.newKey(), epoch: 1, with: other.kit))
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(300)) }
        await #expect(throws: NativeSyncError.wrongKitCode) {
            _ = try await all[2].engine.enterCopy(.code(kit.kitCode.text))
        }
        #expect(try await scene.salt(of: all[2]) == salt)
        try await all[2].engine.answerNo()
        let written = try #require(await cloud.key)
        let ownKey = try #require(try await scene.key(of: all[2]))
        #expect(try scene.crypto.open(written, epoch: 1, with: kit.kit) == ownKey)
        #expect(try await all[2].engine.sync(at: scene.at(310)).enabled)
    }

    @Test func keyRecordThatComesBack() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldRecord = try #require(await cloud.key)
        try await scene.remove([all[1]], on: all[0])
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(300)) }
        await cloud.setRecoveryRecord(oldRecord)
        _ = try await all[0].commit([.event(try scene.records.expense("4.20"))], at: scene.at(310))
        _ = try await all[0].engine.sync(at: scene.at(320))
        let events = try await all[2].book().events
        let change = await cloud.change
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(330)) }
        #expect(await cloud.change == change)
        #expect(try await all[2].book().events == events)
        #expect(try await all[2].engine.question() != nil)
    }

    @Test func oldKeyRecordRestored() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let oldRecord = try #require(await cloud.key)
        try await scene.remove([all[1]], on: all[0])
        await cloud.setRecoveryRecord(oldRecord)
        #expect(try await all[0].engine.sync(at: scene.at(300)).notices.contains(.leftKeyRecord))
        #expect(await cloud.key == oldRecord)
        try await all[0].engine.writeKeyRecords()
        #expect(await cloud.key?.salt == (try await scene.salt(of: all[0])))
        #expect(try await all[0].engine.sync(at: scene.at(310)).notices.isEmpty)
    }

    @Test func noticeForASafeChange() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldRecord = try #require(await cloud.key)
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        #expect(try await all[2].engine.enterCopy(.code(kit.kitCode.text)) == .entered)
        await cloud.setRecoveryRecord(oldRecord)
        #expect(try await all[2].engine.sync(at: scene.at(300)).notices == [.leftKeyRecord])
        #expect(try await all[2].engine.question() == nil)
    }

    @Test func zoneOfTheOwnCopyIsMissing() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        try await cloud.deleteZones(salts: [try await scene.salt(of: all[0])], spaceID: space)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        #expect(try await all[0].engine.question()?.reason == .zoneMissing)
    }

    @Test func noWithAMissingZone() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let salt = try await scene.salt(of: all[0])
        try await cloud.deleteZones(salts: [salt], spaceID: space)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        let change = await cloud.change
        try await all[0].engine.answerNo()
        #expect(await cloud.zoneSalts(spaceID: space).isEmpty)
        #expect(await cloud.change == change)
        #expect(try await all[0].engine.question() == nil)
        #expect(await all[0].keys.vault(spaceID: space)?.lostCopy == true)
        await #expect(throws: NativeSyncError.cloudCopyRemoved) { _ = try await all[0].engine.sync(at: scene.at(310)) }
        await #expect(throws: NativeSyncError.cloudCopyRemoved) { _ = try await all[0].engine.sync(at: scene.at(320)) }
        #expect(try await all[0].engine.question() == nil)
    }

    @Test func turnOnAfterAStopForAMissingZone() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let lostSalt = try await scene.salt(of: all[0])
        let lostKit = try await scene.kit(of: all[0])
        try await cloud.deleteZones(salts: [lostSalt], spaceID: space)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        try await all[0].engine.answerNo()
        try await all[0].engine.disable()
        try await cloud.removeCurrentCopy(spaceID: space)
        let kit = try await all[0].engine.enable()
        let zone = try await scene.lastZone(of: all[0])
        #expect(try scene.proves(zone, of: kit, parent: lostSalt, parentKit: lostKit))
        #expect(try await all[1].engine.enterCopy(.kit(kit)) == .entered)
        #expect(try await scene.salt(of: all[1]) == zone.salt)
    }

    @Test func damagedKeyRecord() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        _ = try await all[0].commit([.event(try scene.records.expense("4.20"))], at: scene.at(250))
        await cloud.damageKeyRecord(true)
        let change = await cloud.change
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        #expect(try await all[0].engine.question()?.reason == .undecodable)
        #expect(await cloud.change == change)
    }

    @Test func noForADamagedKeyRecordEndsTheStop() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        await cloud.damageKeyRecord(true)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        try await all[0].engine.answerNo()
        #expect(try await all[0].engine.sync(at: scene.at(310)).notices.contains(.refusedKeyRecord))
        #expect(try await all[0].engine.question() == nil)
    }

    @Test func refusedRecordInTheRetiredPhase() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let foreign = try foreignRecord()
        await cloud.setRecoveryRecord(foreign, phase: .retired)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        await cloud.changeKeyRecordBeforeSaves(1)
        try await all[0].engine.answerNo()
        await cloud.setRecoveryRecord(foreign, phase: .retired)
        #expect(try await all[0].engine.sync(at: scene.at(310)).notices.contains(.refusedKeyRecord))
        #expect(try await all[0].engine.question() == nil)
    }

    @Test func damagedZoneOfAnotherCopy() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let other = try await scene.makeCopy(grants: [all[1]])
        await cloud.damageZone(salt: other.salt)
        #expect(try await all[1].engine.sync(at: scene.at(300)).enabled)
        await #expect(throws: NativeSyncError.wrongRecoveryKit) {
            _ = try await all[1].engine.enterCopy(.kit(try scene.crypto.newRecoveryKit(spaceID: space)))
        }
    }
}
