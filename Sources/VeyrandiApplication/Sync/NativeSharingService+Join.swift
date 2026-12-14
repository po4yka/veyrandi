public import Foundation

extension NativeSharingService {
    @discardableResult
    public func join(_ link: NativeSharingInvitationLink, localBook: Bool, at instant: Date) async throws -> Bool {
        let previous = try readAccess(link.spaceID)
        let hasKey = try await services.keys.key(spaceID: link.spaceID) != nil
        try Self.requireJoinable(previous, hasKey: hasKey, localBook: localBook)
        let preview = try await preview(link, at: instant)
        let sharedZone = try await mapped { try await services.authority.accept(shareURL: link.shareURL) }
        do {
            if let joined = previous?.sharedZone, joined.owner != sharedZone.owner {
                throw NativeSharingError.mismatch
            }
            let directory = try await services.authority.directory(spaceID: link.spaceID, sharedZone: sharedZone)
            guard let grant = directory?.grants[link.invitationID] else { throw NativeSharingError.revoked }
            let terms = try openTerms(
                grant, secret: link.secret, spaceID: link.spaceID, invitationID: link.invitationID)
            guard preview.accepted || instant < terms.expiresAt else { throw NativeSharingError.expired }
            guard preview.accepted || terms.role == preview.role else { throw NativeSharingError.mismatch }
            guard let base = grant.keys[1] else { throw NativeSharingError.revoked }
            let key = try open(base, epoch: 1, with: link.secret)
            try services.access.save(
                .init(
                    spaceID: link.spaceID, role: preview.role, issuedAt: instant, sharedZone: sharedZone,
                    invitationID: link.invitationID))
            do {
                try await storeJoinedKeys(
                    key, grant: grant, link: link, previous: previous?.sharedZone, sharedZone: sharedZone)
            } catch {
                await rollbackJoin(link, previous: previous, hasKey: hasKey)
                throw error
            }
        } catch {
            if !preview.accepted { await leaveAfterFailedJoin(link, sharedZone: sharedZone) }
            throw map(error)
        }
        return !preview.accepted
    }

    public func discardJoin(_ link: NativeSharingInvitationLink, leaveCloud: Bool) async throws {
        guard let access = try readAccess(link.spaceID), let zone = access.sharedZone,
            access.invitationID == link.invitationID
        else { throw NativeSharingError.notAllowed }
        try await services.keys.remove(spaceID: link.spaceID)
        try await services.state.remove(spaceID: link.spaceID, deletingBook: false)
        try services.access.remove(spaceID: link.spaceID)
        if leaveCloud {
            try await mapped { try await services.authority.leave(spaceID: link.spaceID, sharedZone: zone) }
        }
    }

    private static func requireJoinable(
        _ previous: NativeSpaceAccessRecord?, hasKey: Bool, localBook: Bool
    ) throws {
        if let previous {
            guard previous.standing != .active || !hasKey else { throw NativeSharingError.alreadyJoined }
            guard previous.isMember else { throw NativeSharingError.mismatch }
        } else if hasKey {
            throw NativeSharingError.alreadyJoined
        } else if localBook {
            throw NativeSharingError.mismatch
        }
    }

    func storeJoinedKeys(
        _ key: NativeSyncKey, grant: NativeShareGrant, link: NativeSharingInvitationLink,
        previous: NativeSharedZone?, sharedZone: NativeSharedZone
    ) async throws {
        var epochs: [Int: NativeSyncKey] = [:]
        for (epoch, record) in grant.keys where epoch > 1 {
            epochs[epoch] = try open(record, epoch: epoch, with: link.secret)
        }
        var vault = try await services.keys.vault(spaceID: link.spaceID) ?? NativeSyncVault(spaceID: link.spaceID)
        if try await services.keys.grantKey(spaceID: link.spaceID) == nil {
            try await services.keys.saveGrantKey(try services.crypto.newGrantKey(), spaceID: link.spaceID)
        }
        vault.enterShared(key: key, secret: link.secret, epochs: epochs)
        try await services.keys.write(vault)
        let state = try await services.state.read(spaceID: link.spaceID)
        if state != nil, previous == nil || previous == sharedZone { return }
        try await services.state.save(state?.restarted(salt: nil) ?? .init(), spaceID: link.spaceID)
    }

    func rollbackJoin(
        _ link: NativeSharingInvitationLink, previous: NativeSpaceAccessRecord?, hasKey: Bool
    ) async {
        do {
            if !hasKey { try await services.keys.remove(spaceID: link.spaceID) }
            if let previous {
                try services.access.save(previous)
            } else {
                try services.access.remove(spaceID: link.spaceID)
            }
        } catch {
            NativeFailureLog.record("Join rollback", error)
        }
    }

    func leaveAfterFailedJoin(_ link: NativeSharingInvitationLink, sharedZone: NativeSharedZone) async {
        do {
            try await services.authority.leave(spaceID: link.spaceID, sharedZone: sharedZone)
        } catch {
            NativeFailureLog.record("Join leave cleanup", error)
        }
    }
}
