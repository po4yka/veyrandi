public import Foundation
import VeyrandiCore

extension NativeSyncEngine {
    static let joinLimit = 8

    public func startRemoval(
        at instant: Date? = nil, joining others: [NativeSyncOtherCopy] = []
    ) async throws -> NativeSyncRemovalList {
        try await queue.run { try await self.startedRemoval(at: instant ?? self.now(), joining: others) }
    }

    public func makeRemoval(removing devices: Set<UUID>, grants: Bool) async throws -> NativeSyncRemovalKit {
        try await queue.run { try await self.removal.madeRemoval(removing: devices, grants: grants) }
    }

    public func completeRemoval() async throws -> NativeSyncRemovalResult {
        try await queue.run {
            guard var pending = try await self.services.keys.pendingRemoval(spaceID: self.spaceID), pending.made != nil
            else { throw NativeSyncError.removalNotDone }
            pending.confirmed = true
            try await self.services.keys.savePendingRemoval(pending, spaceID: self.spaceID)
            return try await self.removal.continuedRemoval(pending)
        }
    }

    public func cancelRemoval() async throws {
        try await queue.run {
            guard let pending = try await self.services.keys.pendingRemoval(spaceID: self.spaceID) else { return }
            guard !pending.stepSixStarted else { throw NativeSyncError.removalNotComplete }
            try await self.removal.endUnfinished(pending)
        }
    }

    public func pendingRemoval() async throws -> NativeSyncPendingRemoval? {
        try await services.keys.pendingRemoval(spaceID: spaceID)
    }

    public func unconfirmedDevices() async throws -> [NativeSyncDevice] {
        guard let state = try await services.state.read(spaceID: spaceID) else { return [] }
        return state.unconfirmedDevices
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
            try await removal.endUnfinished(pending)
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
            let (entry, list) = try await removal.joinedCopy(other)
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

}
