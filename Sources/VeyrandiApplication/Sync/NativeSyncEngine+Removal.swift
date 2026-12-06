public import Foundation
import VeyrandiCore

extension NativeSyncEngine {
    static let joinLimit = 8

    public func startRemoval(
        at instant: Date = Date(), joining others: [NativeSyncOtherCopy] = []
    ) async throws -> NativeSyncRemovalList {
        try await queue.run { try await self.startedRemoval(at: instant, joining: others) }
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

    private func startedRemoval(
        at instant: Date, joining others: [NativeSyncOtherCopy]
    ) async throws -> NativeSyncRemovalList {
        if try await services.access?.isMember(spaceID: spaceID) == true {
            throw DomainValidationError.invalidState("member removal")
        }
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID) {
            guard !others.isEmpty, Set(pending.joined.map(\.salt)) != Set(others.map(\.salt)) else {
                return pending.list
            }
            guard pending.made == nil else { throw NativeSyncError.removalNotDone }
            try await endUnfinished(pending)
        }
        guard others.count <= Self.joinLimit else { throw DomainValidationError.invalidState("joining removal") }
        var vault = try await services.keys.vault(spaceID: spaceID)
        var fromStop = vault?.stop != nil || vault?.lostCopy == true
        if !fromStop {
            do {
                _ = try await synced(at: instant, choice: nil)
            } catch NativeSyncError.stopStored {
                fromStop = true
            }
            vault = try await services.keys.vault(spaceID: spaceID)
        }
        guard let state = try await services.state.read(spaceID: spaceID), let salt = state.salt else {
            throw NativeSyncError.notEnabled
        }
        let own = try await services.keys.grantKey(spaceID: spaceID)?.syncID.recordID
        let listed = try await status().devices.filter { $0.id != own }
        var joined: [NativeSyncPendingRemoval.Joined] = []
        var lists: [Set<NativeSyncID>] = []
        for other in others {
            let (entry, list) = try await joinedCopy(other)
            joined.append(entry)
            lists.append(list)
        }
        let entered = vault?.lastCopy?.entered ?? .distantPast
        let pending = NativeSyncPendingRemoval(
            oldSalt: salt, listed: listed, unopened: state.unreadable.count, fromStop: fromStop, joined: joined,
            notInOther: Set(listed.filter { device in lists.contains { !$0.contains(device.syncID) } }.map(\.id)),
            newHere: joined.isEmpty
                ? [] : Set(listed.filter { (vault?.firstRead(of: $0.syncID) ?? .distantPast) > entered }.map(\.id)))
        try await services.keys.savePendingRemoval(pending, spaceID: spaceID)
        return pending.list
    }

    private func joinedCopy(
        _ other: NativeSyncOtherCopy
    ) async throws -> (NativeSyncPendingRemoval.Joined, Set<NativeSyncID>) {
        let kit = try NativeSyncRecoveryKit(spaceID: spaceID, code: other.kit)
        guard case .record(let zone) = try await services.transport.zoneKeyRecord(salt: other.salt, spaceID: spaceID),
            zone.salt == other.salt, let key = openedZone(zone, with: kit)
        else { throw NativeSyncError.wrongRecoveryKit }
        let carried =
            try zone.carried.isEmpty ? [] : services.crypto.openCarried(zone.carried, salt: zone.salt, with: kit)
        let fetched = try await services.transport.fetch(salt: other.salt, spaceID: spaceID, after: nil)
        let devices = applyDeviceRecords(
            fetched.envelopes, deleted: [], to: freshState(salt: other.salt), ring: [1: key],
            identity: try await services.transport.accountIdentity())
        return (
            .init(
                salt: other.salt, parentKey: try services.crypto.parentKey(of: kit, salt: other.salt),
                carried: carried, kitMark: services.crypto.kitMark(of: kit)),
            Set(devices.devices.filter(\.listed).map(\.syncID))
        )
    }

    private func madeRemoval(removing devices: Set<UUID>, grants: Bool) async throws -> NativeSyncRemovalKit {
        guard var pending = try await services.keys.pendingRemoval(spaceID: spaceID), !pending.confirmed else {
            throw NativeSyncError.removalNotDone
        }
        if let made = pending.made {
            let kit = try NativeSyncRecoveryKit(spaceID: spaceID, code: made.kit)
            return .init(kit: kit, kitCode: try services.crypto.kitCode(of: kit))
        }
        guard !devices.isEmpty || !pending.joined.isEmpty else {
            throw DomainValidationError.invalidState("removal without a device")
        }
        guard devices.isSubset(of: pending.listed.map(\.id)) else {
            throw DomainValidationError.invalidState("removal of a device that is not listed")
        }
        let key = try services.crypto.newKey()
        let kit = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let account = try services.crypto.seal(key, epoch: 1, with: kit)
        let zone = try newZoneRecord(
            key: key, kit: kit, salt: account.salt, vault: try await services.keys.vault(spaceID: spaceID),
            joined: pending.joined)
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
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID), let made = pending.made {
            try await markJoined(pending)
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
