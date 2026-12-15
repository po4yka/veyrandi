import Foundation
import VeyrandiCore

struct NativeSyncRemovalCoordinator: Sendable {
    let exchange: NativeSyncExchange
    let enrollment: NativeSyncEnrollment

    var spaceID: SpaceID { exchange.spaceID }
    var services: NativeSyncServices { exchange.services }

    private func stopped() async throws {
        try await services.related?.clearAnchors()
        try await services.keys.remove(spaceID: spaceID)
        try await services.state.remove(spaceID: spaceID, deletingBook: false)
    }

    func joinedCopy(
        _ other: NativeSyncOtherCopy
    ) async throws -> (NativeSyncPendingRemoval.Joined, Set<NativeSyncID>) {
        let kit = try NativeSyncRecoveryKit(spaceID: spaceID, code: other.kit)
        guard case .record(let zone) = try await services.transport.zoneKeyRecord(salt: other.salt, spaceID: spaceID),
            zone.salt == other.salt, let key = enrollment.openedZone(zone, with: kit)
        else { throw NativeSyncError.wrongRecoveryKit }
        let carried =
            try zone.carried.isEmpty ? [] : services.crypto.openCarried(zone.carried, salt: zone.salt, with: kit)
        let fetched = try await services.transport.fetch(salt: other.salt, spaceID: spaceID, after: nil)
        let devices = exchange.applyDeviceRecords(
            fetched.envelopes, deleted: [], to: exchange.freshState(salt: other.salt), ring: [1: key],
            identity: try await services.transport.accountIdentity())
        return (
            .init(
                salt: other.salt, parentKey: try services.crypto.parentKey(of: kit, salt: other.salt),
                carried: carried, kitMark: services.crypto.kitMark(of: kit)),
            Set(devices.devices.filter(\.listed).map(\.syncID))
        )
    }

    func madeRemoval(removing devices: Set<UUID>, grants: Bool) async throws -> NativeSyncRemovalKit {
        guard var pending = try await services.keys.pendingRemoval(spaceID: spaceID) else {
            throw NativeSyncError.removalNotDone
        }
        if let made = pending.made {
            let kit = try NativeSyncRecoveryKit(spaceID: spaceID, code: made.kit)
            return .init(kit: kit, kitCode: try services.crypto.kitCode(of: kit))
        }
        guard !pending.confirmed, !devices.isEmpty || !pending.joined.isEmpty else {
            throw DomainValidationError.invalidState("removal without a device")
        }
        guard let owner = try await services.state.copyTarget(spaceID: spaceID)?.account,
            try await enrollment.ownerAccount() == owner
        else { throw NativeSyncError.accountUnavailable }
        let key = try services.crypto.newKey()
        let kit = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let account = try services.crypto.seal(key, epoch: 1, with: kit)
        let zone = try enrollment.newZoneRecord(
            key: key, kit: kit, salt: account.salt, vault: try await services.keys.vault(spaceID: spaceID),
            joined: pending.joined)
        let remaining = pending.listed.filter { !devices.contains($0.id) }
        pending.made = .init(
            key: key.bytes, kit: kit.code, sourceKeys: try await exchange.keyRing().mapValues(\.bytes),
            ownerAccount: owner, account: account, zone: zone,
            removed: pending.listed.filter { devices.contains($0.id) }.map(\.syncID),
            granted: grants ? remaining : [], remaining: remaining)
        try await services.keys.savePendingRemoval(pending, spaceID: spaceID)
        return .init(kit: kit, kitCode: try services.crypto.kitCode(of: kit))
    }

    func resumeRemoval() async throws {
        guard let pending = try await services.keys.pendingRemoval(spaceID: spaceID) else { return }
        guard pending.confirmed else { return }
        _ = try await continuedRemoval(pending)
    }

    func settleRemoval() async throws {
        guard let pending = try await services.keys.pendingRemoval(spaceID: spaceID) else { return }
        guard pending.stepSixStarted else {
            try await endUnfinished(pending)
            throw NativeSyncError.removalNotDone
        }
        do {
            _ = try await continuedRemoval(pending)
        } catch {
            NativeFailureLog.record("Removal", error)
            throw NativeSyncError.removalNotComplete
        }
    }

    func stoppedDuringRemoval() async throws {
        for _ in 1...NativeSyncServices.keySaveLimit {
            guard let pending = try await services.keys.pendingRemoval(spaceID: spaceID) else {
                return try await stopped()
            }
            guard pending.stepSixStarted else {
                try await endUnfinished(pending)
                try await stopped()
                throw NativeSyncError.removalNotDone
            }
            do {
                _ = try await continuedRemoval(pending)
                return try await stopped()
            } catch {
                NativeFailureLog.record("Removal", error)
            }
        }
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID), let made = pending.made {
            try await markJoined(pending)
            try await enrollment.enter(
                made.zone, key: try NativeSyncKey(bytes: made.key),
                kit: try NativeSyncRecoveryKit(spaceID: spaceID, code: made.kit))
        }
        try await services.keys.removePendingRemoval(spaceID: spaceID)
        try await stopped()
        throw NativeSyncError.removalNotComplete
    }

    func endPendingRemoval() async throws {
        guard let pending = try await services.keys.pendingRemoval(spaceID: spaceID) else { return }
        try await markKit(of: pending)
        try await services.keys.removePendingRemoval(spaceID: spaceID)
    }

    func endUnfinished(_ pending: NativeSyncPendingRemoval) async throws {
        if let salt = pending.newSalt { try await services.transport.deleteZones(salts: [salt], spaceID: spaceID) }
        try await endPendingRemoval()
    }

    func markJoined(_ pending: NativeSyncPendingRemoval) async throws {
        guard !pending.joined.isEmpty, var vault = try await services.keys.vault(spaceID: spaceID) else { return }
        let before = vault
        for joined in pending.joined {
            let marked = vault.markKit(joined.kitMark)
            if !vault.addOtherCopy(joined.salt) || !marked {
                NativeFailureLog.record("Joining removal", NativeSyncError.storageFull)
            }
        }
        if vault != before { try await services.keys.write(vault) }
    }

    private func markKit(of pending: NativeSyncPendingRemoval) async throws {
        guard let made = pending.made, var vault = try await services.keys.vault(spaceID: spaceID) else { return }
        let kit = try NativeSyncRecoveryKit(spaceID: spaceID, code: made.kit)
        if !vault.markKit(services.crypto.kitMark(of: kit)) {
            NativeFailureLog.record("Removal kit mark", NativeSyncError.storageFull)
        }
        try await services.keys.write(vault)
    }
}
