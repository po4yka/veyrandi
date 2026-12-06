import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

struct NativeSyncTurnOnTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()
    private let crypto = CryptoKitSyncCrypto()

    init() throws { records = try NativeSyncRecords() }

    private func device(_ name: String = "Synthetic iPhone") async throws -> NativeSyncTestDevice {
        let device = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: name)
        try await device.commit(records.setup, at: records.start)
        return device
    }

    private func copy(parents: [NativeSyncParentProof] = []) throws -> (
        NativeSyncKeyRecord, NativeSyncZoneKeyRecord, NativeSyncRecoveryKit
    ) {
        let kit = try crypto.newRecoveryKit(spaceID: records.space)
        let key = try crypto.newKey()
        let record = try crypto.seal(key, epoch: 1, with: kit)
        let zone = try crypto.sealZone(key, salt: record.salt, parents: parents, carried: Data(), with: kit)
        return (record, zone, kit)
    }

    private func zoneRecord(of kit: NativeSyncRecoveryKit) async throws -> NativeSyncZoneKeyRecord {
        for salt in await cloud.zoneSalts(spaceID: records.space) {
            if let record = await cloud.zoneKeyRecord(salt: salt, spaceID: records.space).record,
                (try? crypto.openZone(record, with: kit)) != nil
            {
                return record
            }
        }
        throw NativeSyncError.notEnabled
    }

    @Test func turnOnWritesTheZoneKeyRecordAndTheActivePhase() async throws {
        let first = try await device()
        defer { first.remove() }
        let kit = try await first.engine.enable()
        let zone = try await zoneRecord(of: kit)
        #expect(zone.parents.isEmpty)
        #expect(await cloud.phase == .active)
        #expect(await cloud.key?.salt == zone.salt)
        let vault = try #require(await first.keys.vault(spaceID: records.space))
        #expect(vault.turnOn == nil)
        #expect(vault.lastCopy?.zoneRecord == zone)
        #expect(try crypto.openZone(zone, with: kit) == vault.key())
    }

    @Test func keyRecordInThePreparingPhase() async throws {
        let first = try await device()
        defer { first.remove() }
        _ = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let zones = await cloud.zones.count
        let (other, _, _) = try copy()
        await cloud.setRecoveryRecord(other, phase: .preparing)
        await #expect(throws: NativeSyncError.stopStored) {
            try await first.engine.sync(at: records.start.addingTimeInterval(60))
        }
        #expect(await cloud.zones.count == zones)
        #expect(await cloud.zoneKeyRecord(salt: other.salt, spaceID: records.space) == .noZone)
        let vault = try #require(await first.keys.vault(spaceID: records.space))
        #expect(vault.stop?.reason == .preparing)
        #expect(vault.stops == 1)
        await #expect(throws: NativeSyncError.stopStored) {
            try await first.engine.sync(at: records.start.addingTimeInterval(90))
        }
    }

    @Test func turnOnThatWasInterrupted() async throws {
        let first = try await device()
        defer { first.remove() }
        await cloud.setFailMakeZone(true)
        await #expect(throws: NativeSyncError.transport) { try await first.engine.enable() }
        #expect(await cloud.phase == .preparing)
        let interrupted = try #require(await first.keys.vault(spaceID: records.space))
        let mark = try #require(interrupted.turnOn)
        #expect(mark.marks(await cloud.key))
        await cloud.setFailMakeZone(false)
        let status = try await first.engine.sync(at: records.start.addingTimeInterval(60))
        #expect(status.enabled)
        #expect(await cloud.phase == .active)
        let vault = try #require(await first.keys.vault(spaceID: records.space))
        #expect(vault.stop == nil && vault.turnOn == nil)
        #expect(try vault.key() == interrupted.key() && vault.kit() == interrupted.kit())
        let kit = try #require(try vault.kit())
        #expect(try await zoneRecord(of: kit) == interrupted.lastCopy?.zoneRecord)
        #expect(try crypto.open(try #require(await cloud.key), epoch: 1, with: kit) == vault.key())
        #expect(try await first.engine.recoveryKit() == kit)
    }

    @Test func aTurnOnThatIsInterruptedAgainCompletesWhenThePersonTurnsSyncOnAgain() async throws {
        let first = try await device()
        defer { first.remove() }
        await cloud.setFailMakeZone(true)
        await #expect(throws: NativeSyncError.transport) { try await first.engine.enable() }
        let interrupted = try #require(await first.keys.vault(spaceID: records.space))
        await cloud.setFailMakeZone(false)
        let kit = try await first.engine.enable()
        #expect(try kit == interrupted.kit())
        #expect(await cloud.zones.count == 1)
    }

    @Test func turnOnOverAKeyRecordWithoutAnOpenCopy() async throws {
        let (other, _, _) = try copy()
        await cloud.restore(other)
        let first = try await device()
        defer { first.remove() }
        let kit = try await first.engine.enable()
        let written = try #require(await cloud.key)
        #expect(written != other)
        let key = try await first.keys.key(spaceID: records.space)
        #expect(try crypto.open(written, epoch: 1, with: kit) == key)
        #expect(await cloud.phase == .active)
        #expect(try await zoneRecord(of: kit).salt == written.salt)
    }

    @Test func turnOnWhileACopyIsOpen() async throws {
        let first = try await device()
        defer { first.remove() }
        _ = try await first.engine.enable()
        let before = await cloud.key
        let second = try await device("Synthetic Mac")
        defer { second.remove() }
        await #expect(throws: NativeSyncError.alreadyEnabled) { try await second.engine.enable() }
        let (other, _, _) = try copy()
        await cloud.setRecoveryRecord(other, phase: .retired)
        await #expect(throws: NativeSyncError.alreadyEnabled) { try await second.engine.enable() }
        #expect(await cloud.key == other && before != other)
        #expect(await second.keys.vault(spaceID: records.space) == nil)
        #expect(await second.keys.grantKey(spaceID: records.space) == nil)
    }

    @Test func turnOnThatCannotSaveTheKeyRecordLeavesNoKeys() async throws {
        let first = try await device()
        defer { first.remove() }
        await cloud.changeKeyRecordBeforeSaves(NativeSyncEngine.keySaveLimit)
        await #expect(throws: NativeSyncError.keyRecordChanged) { _ = try await first.engine.enable() }
        #expect(await first.keys.vault(spaceID: records.space) == nil)
        #expect(await first.keys.grantKey(spaceID: records.space) == nil)
        #expect(try await first.engine.status() == .off)
        _ = try await first.engine.enable()
        #expect(try await first.engine.sync(at: records.start.addingTimeInterval(60)).enabled)
    }

    @Test func turnOnAfterTheCopyWasDeleted() async throws {
        let first = try await device()
        defer { first.remove() }
        let lostKit = try await first.engine.enable()
        _ = try await first.engine.sync(at: records.start)
        let second = try await device("Synthetic Mac")
        defer { second.remove() }
        try await second.engine.join(lostKit)
        let lost = try #require(await second.keys.vault(spaceID: records.space)?.lastCopy)
        try await cloud.removeCurrentCopy(spaceID: records.space)
        try await first.engine.disable()
        let kit = try await first.engine.enable()
        let zone = try await zoneRecord(of: kit)
        let proof = try #require(zone.parents.first { $0.salt == lost.salt })
        #expect(
            crypto.isValid(
                proof, parent: lost.parentKey, copySalt: zone.salt, kitMark: crypto.kitMark(of: kit),
                spaceID: records.space))
        #expect(try crypto.openCarried(zone.carried, salt: zone.salt, with: kit).map(\.salt) == [lost.salt])
        try await second.engine.join(kit)
        #expect(await second.keys.vault(spaceID: records.space)?.lastCopy?.salt == zone.salt)
        #expect(try await second.engine.sync(at: records.start.addingTimeInterval(60)).enabled)
    }

    @Test func deleteTheEarlierCopies() async throws {
        let first = try await device()
        defer { first.remove() }
        let firstKit = try await first.engine.enable()
        let left = try await zoneRecord(of: firstKit)
        let (named, namedZone, _) = try copy()
        await cloud.setZone(named.salt, key: namedZone)
        let parent = try NativeSyncParentProof(salt: named.salt, proof: Data(repeating: 9, count: 32))
        let kit = try crypto.newRecoveryKit(spaceID: records.space)
        let key = try crypto.newKey()
        let moved = try crypto.seal(key, epoch: 1, with: kit)
        let own = try crypto.parentProof(
            crypto.parentKey(of: firstKit, salt: left.salt), copySalt: moved.salt, kitMark: crypto.kitMark(of: kit),
            spaceID: records.space)
        let movedZone = try crypto.sealZone(key, salt: moved.salt, parents: [parent, own], carried: Data(), with: kit)
        await cloud.restore(moved, zone: movedZone)
        try await first.engine.join(kit)
        #expect(try await first.engine.earlierCopies() == 1)
        try await first.engine.deleteEarlierCopies()
        #expect(await cloud.zoneKeyRecord(salt: left.salt, spaceID: records.space) == .noZone)
        #expect(await cloud.zoneKeyRecord(salt: moved.salt, spaceID: records.space) == .record(movedZone))
        #expect(await cloud.zoneKeyRecord(salt: named.salt, spaceID: records.space) == .record(namedZone))
        #expect(try await first.engine.earlierCopies() == 0)
    }

    @Test func deleteEachCopyDeletesEachZoneOfTheBook() async throws {
        let first = try await device()
        defer { first.remove() }
        _ = try await first.engine.enable()
        let (other, otherZone, _) = try copy()
        await cloud.setZone(other.salt, key: otherZone)
        #expect(try await first.engine.eachCopy() == 2)
        try await first.engine.deleteEachCopy()
        #expect(await cloud.zones.isEmpty)
        #expect(try await first.engine.eachCopy() == 0)
    }

    @Test func aZoneKeyRecordOpensOnlyWithItsKitAndItsParentList() throws {
        let parent = try NativeSyncParentProof(
            salt: Data(repeating: 4, count: 32), proof: Data(repeating: 5, count: 32))
        let (_, zone, kit) = try copy(parents: [parent])
        #expect(throws: Never.self) { try crypto.openZone(zone, with: kit) }
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.openZone(zone, with: try crypto.newRecoveryKit(spaceID: records.space))
        }
        let changed = NativeSyncZoneKeyRecord(salt: zone.salt, sealed: zone.sealed, parents: [], carried: zone.carried)
        #expect(throws: NativeSyncError.wrongRecoveryKit) { try crypto.openZone(changed, with: kit) }
        #expect(throws: NativeSyncError.wrongRecoveryKit) {
            try crypto.open(.init(salt: zone.salt, sealed: zone.sealed), epoch: 1, with: kit)
        }
    }
}
