public import Foundation
import VeyrandiCore

extension NativeSyncEngine {
    public func startRemoval(at instant: Date = Date()) async throws -> NativeSyncRemovalList {
        try await queue.run { try await self.startedRemoval(at: instant) }
    }

    public func makeRemoval(removing devices: Set<UUID>, grants: Bool) async throws -> NativeSyncRemovalKit {
        try await queue.run { try await self.madeRemoval(removing: devices, grants: grants) }
    }

    public func completeRemoval() async throws -> NativeSyncRemovalResult {
        try await queue.run {
            guard var pending = try await self.services.keys.pendingRemoval(spaceID: self.spaceID), pending.made != nil
            else { throw NativeSyncError.removalNotDone }
            pending.confirmed = true
            try await self.services.keys.savePendingRemoval(pending, spaceID: self.spaceID)
            return try await self.continuedRemoval(pending)
        }
    }

    public func cancelRemoval() async throws {
        try await queue.run {
            guard let pending = try await self.services.keys.pendingRemoval(spaceID: self.spaceID) else { return }
            guard !pending.stepSixStarted else { throw NativeSyncError.removalNotComplete }
            try await self.endUnfinished(pending)
        }
    }

    public func pendingRemoval() async throws -> NativeSyncPendingRemoval? {
        try await services.keys.pendingRemoval(spaceID: spaceID)
    }

    public func unconfirmedDevices() async throws -> [NativeSyncDevice] {
        guard let state = try await services.state.read(spaceID: spaceID) else { return [] }
        return state.awaiting.filter { awaited in
            !state.devices.contains { $0.id == awaited.id && $0.entered != nil && !$0.recordDeleted }
        }
    }

    private func startedRemoval(at instant: Date) async throws -> NativeSyncRemovalList {
        if try await services.access?.isMember(spaceID: spaceID) == true {
            throw DomainValidationError.invalidState("member removal")
        }
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID) {
            return .init(devices: pending.listed, unopened: pending.unopened, fromStop: pending.fromStop)
        }
        let vault = try await services.keys.vault(spaceID: spaceID)
        let fromStop = vault?.stop != nil || vault?.lostCopy == true
        if !fromStop { _ = try await synced(at: instant, choice: nil) }
        guard let state = try await services.state.read(spaceID: spaceID), let salt = state.salt else {
            throw NativeSyncError.notEnabled
        }
        let own = try await services.keys.grantKey(spaceID: spaceID)?.syncID.recordID
        let listed = try await status().devices.filter { $0.id != own }
        let pending = NativeSyncPendingRemoval(
            oldSalt: salt, listed: listed, unopened: state.unreadable.count, fromStop: fromStop)
        try await services.keys.savePendingRemoval(pending, spaceID: spaceID)
        return .init(devices: listed, unopened: pending.unopened, fromStop: fromStop)
    }

    private func madeRemoval(removing devices: Set<UUID>, grants: Bool) async throws -> NativeSyncRemovalKit {
        guard var pending = try await services.keys.pendingRemoval(spaceID: spaceID), !pending.confirmed else {
            throw NativeSyncError.removalNotDone
        }
        if let made = pending.made {
            let kit = try NativeSyncRecoveryKit(spaceID: spaceID, code: made.kit)
            return .init(kit: kit, kitCode: try services.crypto.kitCode(of: kit))
        }
        let key = try services.crypto.newKey()
        let kit = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let account = try services.crypto.seal(key, epoch: 1, with: kit)
        let zone = try newZoneRecord(
            key: key, kit: kit, salt: account.salt, vault: try await services.keys.vault(spaceID: spaceID))
        let remaining = pending.listed.filter { !devices.contains($0.id) }
        pending.made = .init(
            key: key.bytes, kit: kit.code, account: account, zone: zone,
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
        for _ in 1...Self.keySaveLimit {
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
        if let made = try await services.keys.pendingRemoval(spaceID: spaceID)?.made {
            try await enter(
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

    private func endUnfinished(_ pending: NativeSyncPendingRemoval) async throws {
        if let salt = pending.newSalt { try await services.transport.deleteZones(salts: [salt], spaceID: spaceID) }
        try await endPendingRemoval()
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
