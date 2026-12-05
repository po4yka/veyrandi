import Foundation
import VeyrandiCore

extension NativeSyncEngine {
    func enter(
        _ zone: NativeSyncZoneKeyRecord, key: NativeSyncKey, kit: NativeSyncRecoveryKit,
        turnOn: NativeSyncKeyRecord? = nil
    ) async throws {
        if try await services.keys.grantKey(spaceID: spaceID) == nil {
            try await services.keys.saveGrantKey(try services.crypto.newGrantKey(), spaceID: spaceID)
        }
        let carried =
            try zone.carried.isEmpty ? [] : services.crypto.openCarried(zone.carried, salt: zone.salt, with: kit)
        var vault = try await services.keys.vault(spaceID: spaceID) ?? NativeSyncVault(spaceID: spaceID)
        let complete = vault.enter(
            .init(
                salt: zone.salt, sealed: zone.sealed, parents: zone.parents, entered: Date(),
                parentKey: try services.crypto.parentKey(of: kit, salt: zone.salt),
                carried: carried,
                sealedCarried: zone.carried),
            key: key, kit: kit, kitMark: services.crypto.kitMark(of: kit))
        vault.turnOn = turnOn.map(NativeSyncTurnOnMark.init)
        if !complete { NativeFailureLog.record("Sync item", NativeSyncError.storageFull) }
        try await services.keys.write(vault)
    }

    func newZoneRecord(
        key: NativeSyncKey, kit: NativeSyncRecoveryKit, salt: Data, vault: NativeSyncVault?,
        joined: [NativeSyncPendingRemoval.Joined] = []
    ) throws -> NativeSyncZoneKeyRecord {
        let parents = NativeSyncParentKey.parentList(
            others: joined.map(\.parentKey), last: vault?.lastCopy?.parentKey,
            left: vault?.leftCopies.compactMap(\.parentKey) ?? [],
            carriedOfLast: vault?.lastCopy?.carried ?? [], carriedOfOthers: joined.flatMap(\.carried))
        let mark = services.crypto.kitMark(of: kit)
        let proofs = try parents.map {
            try services.crypto.parentProof($0, copySalt: salt, kitMark: mark, spaceID: spaceID)
        }
        return try services.crypto.sealZone(
            key, salt: salt, parents: proofs, carried: try services.crypto.sealCarried(parents, salt: salt, with: kit),
            with: kit)
    }

    func finishTurnOn(_ record: NativeSyncKeyRecord, zone: NativeSyncZoneKeyRecord) async throws {
        switch try await services.transport.zoneKeyRecord(salt: zone.salt, spaceID: spaceID) {
        case .noZone:
            try await services.transport.makeZone(salt: zone.salt, spaceID: spaceID)
            try await services.transport.writeZoneKeyRecord(zone, spaceID: spaceID)
        case .noRecord: try await services.transport.writeZoneKeyRecord(zone, spaceID: spaceID)
        case .record(let written): guard written == zone else { throw NativeSyncError.keyRecordChanged }
        }
        let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        guard let read, NativeSyncTurnOnMark(record).marks(read.key) else { throw NativeSyncError.keyRecordChanged }
        if read.phase == .preparing {
            try await services.transport.saveAccountKeyRecord(record, phase: .active, over: read, spaceID: spaceID)
        }
        guard var vault = try await services.keys.vault(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        vault.turnOn = nil
        try await services.keys.write(vault)
    }

    func completedTurnOn(account: String) async throws -> NativeSyncRecoveryKit? {
        guard var vault = try await services.keys.vault(spaceID: spaceID), let mark = vault.turnOn else { return nil }
        let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        guard let copy = vault.lastCopy, let kit = try vault.kit(), try vault.key() != nil, let read,
            read.phase != .retired, let record = read.key, mark.marks(record)
        else {
            vault.turnOn = nil
            try await services.keys.write(vault)
            return nil
        }
        try await finishTurnOn(record, zone: copy.zoneRecord)
        try await remember(generation: record.generation, account: account)
        if try await services.state.read(spaceID: spaceID) == nil {
            try await services.state.save(freshState(salt: record.salt), spaceID: spaceID)
        }
        await announceNow()
        return kit
    }

    func opens(_ record: NativeSyncKeyRecord, kit: NativeSyncRecoveryKit, to key: NativeSyncKey) -> Bool {
        do { return try services.crypto.open(record, epoch: 1, with: kit) == key } catch { return false }
    }

    func openCopies() async throws -> [Data] {
        var open: [Data] = []
        for salt in try await services.transport.zoneSalts(spaceID: spaceID)
        where try await services.transport.zoneKeyRecord(salt: salt, spaceID: spaceID).record != nil {
            open.append(salt)
        }
        return open
    }

    func remember(generation: String, account: String) async throws {
        guard try await services.transport.accountIdentity() == account else {
            throw NativeSyncError.accountUnavailable
        }
        try await services.state.setCopyTarget(.init(account: account, generation: generation), spaceID: spaceID)
    }
}
