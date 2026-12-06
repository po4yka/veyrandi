import CryptoKit
import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSyncCopyScene {
    struct Copy {
        let salt: Data
        let kit: NativeSyncRecoveryKit
        let zone: NativeSyncZoneKeyRecord
    }

    let records: NativeSyncRecords
    let cloud = NativeSyncTestCloud()
    let crypto = CryptoKitSyncCrypto()

    init() throws { records = try NativeSyncRecords() }

    var space: SpaceID { records.space }

    func at(_ seconds: Double) -> Date { records.start.addingTimeInterval(seconds) }

    func devices(_ count: Int) async throws -> ([NativeSyncTestDevice], NativeSyncRecoveryKit) {
        let first = try NativeSyncTestDevice(space: space, cloud: cloud, name: "Synthetic device 1")
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync(at: at(1))
        var all = [first]
        for index in 1..<count {
            all.append(try await join(kit, name: "Synthetic device \(index + 1)", at: Double(index) * 10))
        }
        _ = try await first.engine.sync(at: at(100))
        return (all, kit)
    }

    func join(_ kit: NativeSyncRecoveryKit, name: String, at seconds: Double) async throws -> NativeSyncTestDevice {
        let device = try NativeSyncTestDevice(space: space, cloud: cloud, name: name)
        try await device.engine.join(kit)
        _ = try await device.engine.sync(at: at(seconds))
        return device
    }

    @discardableResult
    func remove(
        _ removed: [NativeSyncTestDevice], on owner: NativeSyncTestDevice, grants: Bool = true,
        joining others: [NativeSyncOtherCopy] = []
    ) async throws -> (NativeSyncRemovalKit, NativeSyncRemovalResult) {
        let kit = try await prepare(removed, on: owner, grants: grants, joining: others)
        return (kit, try await owner.engine.completeRemoval())
    }

    func prepare(
        _ removed: [NativeSyncTestDevice], on owner: NativeSyncTestDevice, grants: Bool = true,
        joining others: [NativeSyncOtherCopy] = []
    ) async throws -> NativeSyncRemovalKit {
        _ = try await owner.engine.startRemoval(at: at(200), joining: others)
        var ids: Set<UUID> = []
        for device in removed { ids.insert(try await device.recordID()) }
        return try await owner.engine.makeRemoval(removing: ids, grants: grants)
    }

    func salt(of device: NativeSyncTestDevice) async throws -> Data {
        try #require(await device.keys.vault(spaceID: space)?.lastCopy?.salt)
    }

    func kit(of device: NativeSyncTestDevice) async throws -> NativeSyncRecoveryKit {
        try #require(try await device.keys.kit(spaceID: space))
    }

    func key(of device: NativeSyncTestDevice) async throws -> NativeSyncKey? {
        try await device.keys.key(spaceID: space)
    }

    func grantKey(of device: NativeSyncTestDevice) async throws -> NativeSyncGrantKey {
        try #require(await device.keys.grantKey(spaceID: space))
    }

    func code(_ kit: NativeSyncRecoveryKit) throws -> String { try crypto.kitCode(of: kit).text }

    func lastZone(of device: NativeSyncTestDevice) async throws -> NativeSyncZoneKeyRecord {
        try #require(await device.keys.vault(spaceID: space)?.lastCopy?.zoneRecord)
    }

    func makeCopy(
        kit given: NativeSyncRecoveryKit? = nil, parents: [(salt: Data, kit: NativeSyncRecoveryKit)] = [],
        grants: [NativeSyncTestDevice] = [], salt chosen: Data? = nil
    ) async throws -> Copy {
        let kit = try given ?? crypto.newRecoveryKit(spaceID: space)
        let salt = chosen ?? SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
        let mark = crypto.kitMark(of: kit)
        let proofs = try parents.map {
            try crypto.parentProof(
                crypto.parentKey(of: $0.kit, salt: $0.salt), copySalt: salt, kitMark: mark, spaceID: space)
        }
        let zone = try crypto.sealZone(try crypto.newKey(), salt: salt, parents: proofs, carried: Data(), with: kit)
        await cloud.setZone(salt, key: zone)
        for device in grants { try await grant(kit, to: device, salt: salt) }
        return .init(salt: salt, kit: kit, zone: zone)
    }

    func grant(_ kit: NativeSyncRecoveryKit, to device: NativeSyncTestDevice, salt: Data) async throws {
        let key = try await grantKey(of: device)
        await cloud.setGrant(try crypto.sealGrant(kit, to: key.publicKey, salt: salt), for: key.syncID, salt: salt)
    }

    func proves(
        _ zone: NativeSyncZoneKeyRecord, of zoneKit: NativeSyncRecoveryKit, parent salt: Data,
        parentKit: NativeSyncRecoveryKit
    ) throws -> Bool {
        let key = try crypto.parentKey(of: parentKit, salt: salt)
        let mark = crypto.kitMark(of: zoneKit)
        return zone.parents.contains {
            $0.salt == salt && crypto.isValid($0, parent: key, copySalt: zone.salt, kitMark: mark, spaceID: space)
        }
    }
}
