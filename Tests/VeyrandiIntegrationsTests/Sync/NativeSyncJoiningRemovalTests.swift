import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncJoiningRemovalTests {
    struct TwoRemovals {
        let all: [NativeSyncTestDevice]
        let first: NativeSyncRemovalKit
        let second: NativeSyncRemovalKit
        let firstSalt: Data
        let secondSalt: Data
    }

    let scene: NativeSyncCopyScene

    init() throws { scene = try NativeSyncCopyScene() }

    var space: SpaceID { scene.space }
    var cloud: NativeSyncTestCloud { scene.cloud }

    func twoRemovals(grantsOfTheSecond: Bool = true) async throws -> TwoRemovals {
        let (all, _) = try await scene.devices(4)
        _ = try await all[0].engine.startRemoval(at: scene.at(200))
        _ = try await all[2].engine.startRemoval(at: scene.at(201))
        let first = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        _ = try await all[0].engine.completeRemoval()
        _ = try await all[0].engine.sync(at: scene.at(210))
        let second = try await all[2].engine.makeRemoval(
            removing: [try await all[3].recordID()], grants: grantsOfTheSecond)
        _ = try await all[2].engine.completeRemoval()
        _ = try await all[2].engine.sync(at: scene.at(220))
        return .init(
            all: all, first: first, second: second, firstSalt: try await scene.salt(of: all[0]),
            secondSalt: try await scene.salt(of: all[2]))
    }

    func otherCopy(_ entry: NativeSyncEntry) throws -> NativeSyncOtherCopy {
        guard case .otherCopy(let copy) = entry else { throw NativeSyncError.notContinued }
        return copy
    }

    func stoppedOtherCopy(_ removals: TwoRemovals) async throws -> NativeSyncOtherCopy {
        await #expect(throws: NativeSyncError.stopStored) {
            _ = try await removals.all[0].engine.sync(at: scene.at(300))
        }
        return try otherCopy(try await removals.all[0].engine.enterCopy(.code(removals.second.kitCode.text)))
    }

    @Test func twoRemovalsAtOnce() async throws {
        let removals = try await twoRemovals()
        let all = removals.all
        defer { all.forEach { $0.remove() } }
        let onA = try await stoppedOtherCopy(removals)
        #expect(onA.copyCheck == (try scene.crypto.copyCheck(of: removals.second.kit)))
        #expect(try otherCopy(try await all[0].engine.enterCopy(.kit(removals.second.kit))).salt == removals.secondSalt)
        #expect(try await all[2].engine.sync(at: scene.at(310)).notices.contains(.otherCopy))
        let onC = try otherCopy(try await all[2].engine.enterCopy(.code(removals.first.kitCode.text)))
        #expect(onC.copyCheck == (try scene.crypto.copyCheck(of: removals.first.kit)))
        #expect(try await scene.salt(of: all[0]) == removals.firstSalt)
        #expect(try await scene.salt(of: all[2]) == removals.secondSalt)

        let (joined, _) = try await scene.remove([all[3]], on: all[0], joining: [onA])
        let zone = try await scene.lastZone(of: all[0])
        #expect(try scene.proves(zone, of: joined.kit, parent: removals.firstSalt, parentKit: removals.first.kit))
        #expect(try scene.proves(zone, of: joined.kit, parent: removals.secondSalt, parentKit: removals.second.kit))
        #expect(try await all[2].engine.enterCopy(.code(joined.kitCode.text)) == .entered)
        for removed in [all[1], all[3]] {
            let syncID = try await scene.grantKey(of: removed).syncID
            #expect(await cloud.grant(for: syncID, salt: zone.salt, spaceID: space) == nil)
        }
    }

    @Test func removalOnADeviceThatDidNotReadAnEarlierRemoval() async throws {
        let (all, _) = try await scene.devices(4)
        defer { all.forEach { $0.remove() } }
        let oldRecord = try #require(await cloud.key)
        let oldZone = try await scene.lastZone(of: all[1])
        try await scene.remove([all[1]], on: all[0])
        _ = try await all[0].engine.sync(at: scene.at(250))
        let firstSalt = try await scene.salt(of: all[0])
        await cloud.setRecoveryRecord(oldRecord)
        await cloud.setZone(oldZone.salt, key: oldZone)
        await cloud.removeGrant(for: try await scene.grantKey(of: all[2]).syncID, salt: firstSalt)
        _ = try await all[2].engine.sync(at: scene.at(260))
        let list = try await all[2].engine.startRemoval(at: scene.at(270))
        #expect(list.devices.contains { $0.name == "Synthetic device 2" })
        _ = try await all[2].engine.makeRemoval(removing: [try await all[3].recordID()], grants: true)
        let second = try await all[2].engine.completeRemoval()
        _ = try await all[2].engine.sync(at: scene.at(280))

        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        let other = try otherCopy(try await all[0].engine.enterCopy(.code(second.kitCode.text)))
        #expect(try await scene.salt(of: all[0]) == firstSalt)
        let (joined, _) = try await scene.remove([all[3]], on: all[0], joining: [other])
        #expect(try await all[2].engine.enterCopy(.code(joined.kitCode.text)) == .entered)
        #expect(try await scene.salt(of: all[2]) == scene.salt(of: all[0]))
    }

    @Test func joiningRemovalsOnTwoDevicesAtOnce() async throws {
        let removals = try await twoRemovals()
        let all = removals.all
        defer { all.forEach { $0.remove() } }
        let onA = try await stoppedOtherCopy(removals)
        let onC = try otherCopy(try await all[2].engine.enterCopy(.code(removals.first.kitCode.text)))
        let kitA = try await scene.prepare([all[3]], on: all[0], joining: [onA])
        let kitC = try await scene.prepare([all[1]], on: all[2], joining: [onC])
        _ = try await all[0].engine.completeRemoval()
        _ = try await all[0].engine.sync(at: scene.at(400))
        _ = try await all[2].engine.completeRemoval()
        _ = try await all[2].engine.sync(at: scene.at(410))
        let zoneA = try await scene.lastZone(of: all[0])
        let zoneC = try await scene.lastZone(of: all[2])
        for (zone, kit) in [(zoneA, kitA.kit), (zoneC, kitC.kit)] {
            #expect(try scene.proves(zone, of: kit, parent: removals.firstSalt, parentKit: removals.first.kit))
            #expect(try scene.proves(zone, of: kit, parent: removals.secondSalt, parentKit: removals.second.kit))
        }
        #expect(Set(await cloud.zoneSalts(spaceID: space)) == [zoneA.salt, zoneC.salt])
        _ = try otherCopy(try await all[2].engine.enterCopy(.code(kitA.kitCode.text)))

        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(420)) }
        let again = try otherCopy(try await all[0].engine.enterCopy(.code(kitC.kitCode.text)))
        let (last, _) = try await scene.remove([], on: all[0], joining: [again])
        #expect(try await all[2].engine.enterCopy(.code(last.kitCode.text)) == .entered)
    }

    @Test func devicesThatTheOtherCopyDoesNotList() async throws {
        let removals = try await twoRemovals()
        let all = removals.all
        defer { all.forEach { $0.remove() } }
        let onA = try await stoppedOtherCopy(removals)
        let list = try await all[0].engine.startRemoval(at: scene.at(320), joining: [onA])
        let removed = try await all[3].recordID()
        let staying = try await all[2].recordID()
        #expect(list.notInOther == [removed])
        #expect(list.selected.contains(removed))
        #expect(!list.selected.contains(staying))
        #expect(Set(list.devices.map(\.id)) == [removed, staying])
    }

    @Test func devicesThatAreNewInThePresentCopy() async throws {
        let removals = try await twoRemovals()
        let late = try await scene.join(removals.second.kit, name: "Synthetic late device", at: 330)
        let all = removals.all
        defer { (all + [late]).forEach { $0.remove() } }
        _ = try await all[2].engine.sync(at: scene.at(340))
        let onC = try otherCopy(try await all[2].engine.enterCopy(.code(removals.first.kitCode.text)))
        let list = try await all[2].engine.startRemoval(at: scene.at(350), joining: [onC])
        #expect(list.newHere == [try await late.recordID()])
        #expect(list.selected.contains(try await late.recordID()))
    }

    @Test func joiningRemovalWithNoDeviceSelected() async throws {
        let removals = try await twoRemovals()
        let all = removals.all
        defer { all.forEach { $0.remove() } }
        _ = try await all[2].engine.startRemoval(at: scene.at(290))
        await #expect(throws: DomainValidationError.self) {
            _ = try await all[2].engine.makeRemoval(removing: [], grants: true)
        }
        try await all[2].engine.cancelRemoval()
        let onA = try await stoppedOtherCopy(removals)
        try await scene.remove([], on: all[0], joining: [onA])
        let salt = try await scene.salt(of: all[0])
        for device in [all[2], all[3]] {
            let syncID = try await scene.grantKey(of: device).syncID
            #expect(await cloud.grant(for: syncID, salt: salt, spaceID: space) != nil)
        }
    }

    @Test func deviceThatOnlyTheOtherCopyLists() async throws {
        let removals = try await twoRemovals()
        let late = try await scene.join(removals.second.kit, name: "Synthetic late device", at: 330)
        let all = removals.all
        defer { (all + [late]).forEach { $0.remove() } }
        let onA = try await stoppedOtherCopy(removals)
        let (joined, _) = try await scene.remove([all[3]], on: all[0], joining: [onA])
        let salt = try await scene.salt(of: all[0])
        #expect(await cloud.grant(for: try await scene.grantKey(of: late).syncID, salt: salt, spaceID: space) == nil)
        #expect(try await late.engine.enterCopy(.kit(joined.kit)) == .entered)
        #expect(try await scene.salt(of: late) == salt)
    }

    @Test func kitOfTheOtherCopyWithoutAGrant() async throws {
        let removals = try await twoRemovals(grantsOfTheSecond: false)
        let all = removals.all
        defer { all.forEach { $0.remove() } }
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[0].engine.enterCopy(.code(removals.second.kitCode.text))
        }
        let other = try otherCopy(try await all[0].engine.enterCopy(.kit(removals.second.kit)))
        #expect(try await scene.salt(of: all[0]) == removals.firstSalt)
        let (joined, _) = try await scene.remove([all[3]], on: all[0], joining: [other])
        let zone = try await scene.lastZone(of: all[0])
        #expect(try scene.proves(zone, of: joined.kit, parent: removals.secondSalt, parentKit: removals.second.kit))
        let vault = try #require(await all[0].keys.vault(spaceID: space))
        #expect(vault.otherCopies == [removals.secondSalt])
        #expect(!vault.leftCopies.contains { $0.salt == removals.secondSalt })
    }

    @Test func otherCopyThatThePersonDoesNotKnow() async throws {
        let (all, _) = try await scene.devices(1)
        defer { all.forEach { $0.remove() } }
        let made = try await scene.makeCopy(grants: [all[0]])
        let status = try await all[0].engine.sync(at: scene.at(300))
        #expect(status.notices.contains(.otherCopy))
        #expect(try await all[0].engine.question() == nil)
        let copies = try await all[0].engine.otherCopies()
        #expect(copies.map(\.copyCheck) == [try scene.crypto.copyCheck(of: made.kit)])
        try await all[0].engine.refuseOtherCopy(try #require(copies.first))
        #expect(!(try await all[0].engine.sync(at: scene.at(310)).notices.contains(.otherCopy)))
        #expect(try await all[0].engine.otherCopies().isEmpty)
    }

    @Test func joiningRemovalThatIsCancelled() async throws {
        let removals = try await twoRemovals()
        let all = removals.all
        defer { all.forEach { $0.remove() } }
        let onA = try await stoppedOtherCopy(removals)
        _ = try await scene.prepare([all[3]], on: all[0], joining: [onA])
        try await all[0].engine.cancelRemoval()
        #expect(try await all[0].engine.otherCopies() == [onA])
        let list = try await all[0].engine.startRemoval(at: scene.at(400), joining: [onA])
        #expect(!list.devices.isEmpty)
        try await all[0].engine.cancelRemoval()
    }

    @Test func earlierCopiesAndACarriedEntry() async throws {
        let (all, _) = try await scene.devices(2)
        let oldZone = try await scene.lastZone(of: all[1])
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        let late = try await scene.join(kit.kit, name: "Synthetic late device", at: 300)
        defer { (all + [late]).forEach { $0.remove() } }
        await cloud.setZone(oldZone.salt, key: oldZone)
        #expect(await late.keys.vault(spaceID: space)?.lastCopy?.carried.map(\.salt) == [oldZone.salt])
        #expect(try await late.engine.earlierCopies() == 0)
        try await late.engine.deleteEarlierCopies()
        #expect(await cloud.zoneSalts(spaceID: space).contains(oldZone.salt))
    }

    @Test func removalAfterAStopForAMissingZone() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let lost = try await scene.salt(of: all[0])
        try await cloud.deleteZones(salts: [lost], spaceID: space)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[0].engine.sync(at: scene.at(300)) }
        try await all[0].engine.answerNo()
        let change = await cloud.change
        let list = try await all[0].engine.startRemoval(at: scene.at(310))
        #expect(list.fromStop)
        #expect(await cloud.change == change)
        _ = try await all[0].engine.makeRemoval(removing: [try await all[1].recordID()], grants: true)
        _ = try await all[0].engine.completeRemoval()
        #expect(try await all[0].engine.sync(at: scene.at(320)).enabled)
        #expect(try await scene.salt(of: all[0]) != lost)
        #expect(await all[0].keys.vault(spaceID: space)?.lostCopy == false)
    }
}
