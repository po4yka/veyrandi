import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncKitProofTests {
    let scene: NativeSyncCopyScene

    init() throws { scene = try NativeSyncCopyScene() }

    var space: SpaceID { scene.space }
    var cloud: NativeSyncTestCloud { scene.cloud }

    @Test func remainingDeviceConfirmsWithTheKitCode() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let operation = try await all[2].commit([.event(try scene.records.expense("4.20"))], at: scene.at(150))
            .identity.operationID
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        _ = try await all[0].commit([.event(try scene.records.expense("7.00"))], at: scene.at(300))
        _ = try await all[0].engine.sync(at: scene.at(310))
        #expect(try await all[2].engine.enterCopy(.code(kit.kitCode.text)) == .entered)
        #expect(try await all[2].engine.sync(at: scene.at(320)).waitingCommands == 0)
        _ = try await all[0].engine.sync(at: scene.at(330))
        let salt = try await scene.salt(of: all[0])
        #expect(try await scene.salt(of: all[2]) == salt)
        #expect(try await all[2].book().events == all[0].book().events)
        let stored = try #require(await cloud.stored(operation, salt: salt, spaceID: space)?.envelope)
        let newKey = try #require(try await scene.key(of: all[0]))
        #expect(throws: Never.self) { try scene.crypto.open(stored, key: newKey) }
    }

    @Test func entryWithoutAStop() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        #expect(try await all[2].engine.question() == nil)
        #expect(try await all[2].engine.enterCopy(.code(kit.kitCode.text)) == .entered)
        #expect(try await scene.salt(of: all[2]) == scene.salt(of: all[0]))
    }

    @Test func removedDeviceRestoresTheKeyRecordBeforeADeviceSyncs() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldRecord = try #require(await cloud.key)
        let oldZone = try await scene.lastZone(of: all[1])
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        let newSalt = try await scene.salt(of: all[0])
        await cloud.setRecoveryRecord(oldRecord)
        await cloud.setZone(oldZone.salt, key: oldZone)
        await cloud.removeGrant(for: try await scene.grantKey(of: all[2]).syncID, salt: newSalt)
        _ = try await all[2].engine.sync(at: scene.at(300))
        #expect(try await all[2].engine.question() == nil)
        #expect(try await scene.salt(of: all[2]) == oldZone.salt)
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[2].engine.enterCopy(.code(kit.kitCode.text))
        }
        #expect(try await all[2].engine.enterCopy(.kit(kit.kit)) == .entered)
        #expect(try await scene.salt(of: all[2]) == newSalt)
    }

    @Test func joinWhileTheKeyRecordInTheDefaultZoneIsThatOfAnotherCopy() async throws {
        let (all, _) = try await scene.devices(2)
        let newcomer = try NativeSyncTestDevice(space: space, cloud: cloud, name: "Synthetic newcomer")
        defer { (all + [newcomer]).forEach { $0.remove() } }
        let oldRecord = try #require(await cloud.key)
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        await cloud.setRecoveryRecord(oldRecord)
        try await newcomer.engine.join(kit.kit)
        let newSalt = try await scene.salt(of: all[0])
        #expect(try await scene.salt(of: newcomer) == newSalt)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await newcomer.engine.sync(at: scene.at(300)) }
        try await newcomer.engine.answerNo()
        #expect(try await newcomer.engine.sync(at: scene.at(310)).enabled)
        #expect(await cloud.key?.salt == newSalt)
        #expect(try await newcomer.book().events == all[0].book().events)
    }

    @Test func copyThatIsNotOpen() async throws {
        let (all, _) = try await scene.devices(1)
        let newcomer = try NativeSyncTestDevice(space: space, cloud: cloud, name: "Synthetic newcomer")
        defer { (all + [newcomer]).forEach { $0.remove() } }
        await cloud.setZone(Data(repeating: 4, count: 32), key: nil)
        await #expect(throws: NativeSyncError.copyNotOpen) {
            try await newcomer.engine.join(try scene.crypto.newRecoveryKit(spaceID: space))
        }
        #expect(try await newcomer.state.read(spaceID: space) == nil)
    }

    @Test func ownLastCopyThatARemovedDeviceMadeAgain() async throws {
        let (all, kit) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let salt = try await scene.salt(of: all[0])
        try await all[0].engine.disable()
        try await cloud.deleteZones(salts: [salt], spaceID: space)
        _ = try await scene.makeCopy(kit: kit, salt: salt)
        await #expect(throws: NativeSyncError.heldKit) { try await all[0].engine.join(kit) }
        #expect(try await all[0].state.read(spaceID: space) == nil)
    }

    @Test func wrongKitCode() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        try await scene.remove([all[1]], on: all[0])
        let key = try await scene.key(of: all[2])
        let change = await cloud.change
        let other = try scene.code(try scene.crypto.newRecoveryKit(spaceID: space))
        await #expect(throws: NativeSyncError.wrongKitCode) { _ = try await all[2].engine.enterCopy(.code(other)) }
        #expect(try await scene.key(of: all[2]) == key)
        #expect(await cloud.change == change)
        #expect(await all[2].keys.vault(spaceID: space)?.wrongCodes == 1)
        await #expect(throws: NativeSyncError.wrongKitCode) { _ = try await all[2].engine.enterCopy(.code("ZZZ")) }
        #expect(await all[2].keys.vault(spaceID: space)?.wrongCodes == 1)
    }

    @Test func copyCheckIsNoInputOfTheEngine() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        let check = try scene.crypto.copyCheck(of: kit.kit).text
        await #expect(throws: NativeSyncError.wrongKitCode) { _ = try await all[2].engine.enterCopy(.code(check)) }
        #expect(await all[2].keys.vault(spaceID: space)?.wrongCodes == 0)
    }

    @Test func tenWrongKitCodes() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        let other = try scene.code(try scene.crypto.newRecoveryKit(spaceID: space))
        for _ in 1...10 {
            await #expect(throws: NativeSyncError.wrongKitCode) {
                _ = try await all[2].engine.enterCopy(.code(other))
            }
        }
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[2].engine.enterCopy(.code(kit.kitCode.text))
        }
        #expect(try await all[2].engine.enterCopy(.kit(kit.kit)) == .entered)
        #expect(await all[2].keys.vault(spaceID: space)?.wrongCodes == 0)
    }

    @Test func oldKitInACopyOfARemovedDevice() async throws {
        let (all, oldKit) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let before = try await scene.salt(of: all[2])
        try await scene.remove([all[1]], on: all[0])
        _ = try await scene.makeCopy(kit: oldKit)
        await #expect(throws: NativeSyncError.heldKit) { _ = try await all[2].engine.enterCopy(.kit(oldKit)) }
        #expect(try await scene.salt(of: all[2]) == before)
    }

    @Test func oldKitInAGrant() async throws {
        let (all, oldKit) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        try await scene.remove([all[1]], on: all[0], grants: false)
        _ = try await scene.makeCopy(kit: oldKit, grants: [all[2]])
        let key = try await scene.key(of: all[2])
        let change = await cloud.change
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[2].engine.enterCopy(.code(try scene.code(oldKit)))
        }
        #expect(try await scene.key(of: all[2]) == key)
        #expect(await cloud.change == change)
    }

    @Test func grantThatARemovedDeviceOverwrites() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        let newSalt = try await scene.salt(of: all[0])
        let made = try scene.crypto.newRecoveryKit(spaceID: space)
        try await scene.grant(made, to: all[2], salt: newSalt)
        let key = try await scene.key(of: all[2])
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[2].engine.enterCopy(.code(kit.kitCode.text))
        }
        #expect(try await scene.key(of: all[2]) == key)
        #expect(try await all[2].engine.enterCopy(.kit(kit.kit)) == .entered)
        #expect(try await scene.salt(of: all[2]) == newSalt)
    }

    @Test func twoZonesThatPass() async throws {
        let (all, oldKit) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldSalt = try await scene.salt(of: all[2])
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        _ = try await scene.makeCopy(kit: kit.kit, parents: [(oldSalt, oldKit)], grants: [all[2]])
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[2].engine.enterCopy(.code(kit.kitCode.text))
        }
        await #expect(throws: NativeSyncError.twoCopies) { _ = try await all[2].engine.enterCopy(.kit(kit.kit)) }
        #expect(try await scene.salt(of: all[2]) == oldSalt)
    }

    @Test func moreThan20Grants() async throws {
        let (all, oldKit) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let salt = try await scene.salt(of: all[1])
        for _ in 0...20 {
            _ = try await scene.makeCopy(parents: [(salt, oldKit)], grants: [all[1]])
        }
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[1].engine.enterCopy(.code("AAAAA-AAAAA"))
        }
        #expect(await all[1].keys.vault(spaceID: space)?.wrongCodes == 0)
        #expect(try await scene.salt(of: all[1]) == salt)
    }

    @Test func deviceWithoutAGrant() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await scene.remove([all[1]], on: all[0], grants: false)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[2].engine.sync(at: scene.at(300)) }
        #expect(try await all[2].engine.question() != nil)
        await #expect(throws: NativeSyncError.wholeKitNeeded) {
            _ = try await all[2].engine.enterCopy(.code(kit.kitCode.text))
        }
        #expect(try await all[2].engine.enterCopy(.kit(kit.kit)) == .entered)
        #expect(try await all[2].engine.question() == nil)
        #expect(try await all[2].engine.sync(at: scene.at(310)).enabled)
    }

    @Test func copyThatDoesNotContinueTheCopyOfTheDevice() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let salt = try await scene.salt(of: all[1])
        let other = try await scene.makeCopy(grants: [all[1]])
        await cloud.setRecoveryRecord(try scene.crypto.seal(try scene.crypto.newKey(), epoch: 1, with: other.kit))
        await #expect(throws: NativeSyncError.stopStored) { _ = try await all[1].engine.sync(at: scene.at(300)) }
        let entry = try await all[1].engine.enterCopy(.code(try scene.code(other.kit)))
        guard case .otherCopy(let copy) = entry else { Issue.record("The device entered the copy"); return }
        #expect(copy.copyCheck == (try scene.crypto.copyCheck(of: other.kit)))
        #expect(try await all[1].engine.question() != nil)
        #expect(try await scene.salt(of: all[1]) == salt)
    }

    @Test func twoRemovalsBehind() async throws {
        let (all, _) = try await scene.devices(4)
        defer { all.forEach { $0.remove() } }
        try await scene.remove([all[1]], on: all[0])
        let (second, _) = try await scene.remove([all[3]], on: all[0])
        #expect(try await all[2].engine.enterCopy(.code(second.kitCode.text)) == .entered)
        #expect(try await scene.salt(of: all[2]) == scene.salt(of: all[0]))
    }

    @Test func removalByADeviceThatJoinedAfterAnEarlierRemoval() async throws {
        let (all, _) = try await scene.devices(4)
        let (first, _) = try await scene.remove([all[1]], on: all[0])
        let late = try await scene.join(first.kit, name: "Synthetic late device", at: 250)
        defer { (all + [late]).forEach { $0.remove() } }
        let (second, _) = try await scene.remove([all[3]], on: late)
        #expect(try await all[2].engine.enterCopy(.code(second.kitCode.text)) == .entered)
        #expect(try await scene.salt(of: all[2]) == scene.salt(of: late))
    }

    @Test func kitOfAnotherCopyInTheSyncSettings() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let salt = try await scene.salt(of: all[0])
        let other = try await scene.makeCopy()
        let entry = try await all[0].engine.enterCopy(.kit(other.kit))
        guard case .otherCopy(let copy) = entry else { Issue.record("The device entered the copy"); return }
        #expect(copy.salt == other.salt)
        #expect(copy.copyCheck == (try scene.crypto.copyCheck(of: other.kit)))
        #expect(try await all[0].engine.sync(at: scene.at(300)).enabled)
        #expect(try await scene.salt(of: all[0]) == salt)
    }

    @Test func parentListThatARemovedDeviceWritesAgain() async throws {
        let (all, _) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        try await scene.remove([all[1]], on: all[0])
        let salt = try await scene.salt(of: all[0])
        let rewritten = try await scene.makeCopy(grants: [all[0]])
        let entry = try await all[0].engine.enterCopy(.code(try scene.code(rewritten.kit)))
        guard case .otherCopy = entry else { Issue.record("The device entered the copy"); return }
        #expect(try await scene.salt(of: all[0]) == salt)
    }

    @Test func copyMadeFromTheCopyOfAnotherRemoval() async throws {
        let (all, oldKit) = try await scene.devices(3)
        defer { all.forEach { $0.remove() } }
        let oldSalt = try await scene.salt(of: all[2])
        try await scene.remove([all[1]], on: all[0])
        let salt = try await scene.salt(of: all[0])
        let made = try await scene.makeCopy(parents: [(oldSalt, oldKit)], grants: [all[0]])
        let status = try await all[0].engine.sync(at: scene.at(300))
        #expect(status.notices.contains(.otherCopy))
        #expect(try await all[0].engine.question() == nil)
        let entry = try await all[0].engine.enterCopy(.code(try scene.code(made.kit)))
        guard case .otherCopy = entry else { Issue.record("The device entered the copy"); return }
        #expect(try await scene.salt(of: all[0]) == salt)
    }

    @Test func moveDeletesNoZone() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        let (kit, _) = try await scene.remove([all[1]], on: all[0])
        let salt = try await scene.salt(of: all[0])
        let next = try await scene.makeCopy(parents: [(salt, kit.kit)], grants: [all[0]])
        let zones = Set(await cloud.zoneSalts(spaceID: space))
        #expect(try await all[0].engine.enterCopy(.code(try scene.code(next.kit))) == .entered)
        #expect(Set(await cloud.zoneSalts(spaceID: space)) == zones)
        #expect(try await scene.salt(of: all[0]) == next.salt)
    }

    @Test func joinIntoACopyThatDoesNotContinueTheLastCopy() async throws {
        let (all, _) = try await scene.devices(2)
        defer { all.forEach { $0.remove() } }
        try await all[1].engine.disable()
        let other = try await scene.makeCopy()
        await #expect(throws: NativeSyncError.notContinued) { try await all[1].engine.join(other.kit) }
        #expect(try await all[1].state.read(spaceID: space) == nil)
    }
}
