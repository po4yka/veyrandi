public import Foundation

extension NativeSharingService {
    @discardableResult
    public func join(_ link: NativeSharingInvitationLink, localBook: Bool, at instant: Date) async throws -> Bool {
        let previous = try readAccess(link.spaceID)
        let vault = try await services.keys.vault(spaceID: link.spaceID)
        let held = try vault?.key() == nil ? nil : vault
        try Self.requireJoinable(previous, link: link, held: held, localBook: localBook)
        let preview = try await preview(link, at: instant)
        let sharedZone = try await mapped { try await services.authority.accept(shareURL: link.shareURL) }
        do {
            try Self.requireSameOwner(previous, link: link, held: held, sharedZone: sharedZone)
            let directory = try await services.authority.directory(spaceID: link.spaceID, sharedZone: sharedZone)
            guard case .link(let sealedTerms, let sealedKeys) = directory?.grants[link.invitationID]?.access else {
                throw NativeSharingError.revoked
            }
            let terms = try openTerms(sealedTerms, secret: link.secret, invitationID: link.invitationID)
            guard instant < terms.expiresAt else { throw NativeSharingError.expired }
            guard preview.accepted || terms.role == preview.role else { throw NativeSharingError.mismatch }
            let keys = try openKeys(sealedKeys, link: link)
            guard keys[1] != nil else { throw NativeSharingError.revoked }
            try await services.authority.acceptReply(
                replyURL: link.replyURL, invitationID: link.invitationID, sharedZone: sharedZone)
            let reply = try await services.authority.reply(
                invitationID: link.invitationID, spaceID: link.spaceID, sharedZone: sharedZone)
            guard reply == nil else { throw NativeSharingError.revoked }
            try services.access.save(
                .init(
                    spaceID: link.spaceID, role: preview.role, issuedAt: instant, sharedZone: sharedZone,
                    invitationID: link.invitationID))
            do {
                try await storeJoinedKeys(
                    keys, link: link, previous: previous?.sharedZone, sharedZone: sharedZone)
            } catch {
                await rollbackJoin(link, previous: previous, vault: held)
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
        _ previous: NativeSpaceAccessRecord?, link: NativeSharingInvitationLink, held: NativeSyncVault?,
        localBook: Bool
    ) throws {
        if let previous {
            let completed =
                localBook && previous.invitationID == link.invitationID && held?.shareInvitation == link.invitationID
            guard previous.standing != .active || held == nil || (previous.isMember && !completed) else {
                throw NativeSharingError.alreadyJoined
            }
            guard previous.isMember else { throw NativeSharingError.mismatch }
        } else if held != nil {
            throw NativeSharingError.alreadyJoined
        } else if localBook {
            throw NativeSharingError.mismatch
        }
    }

    private static func requireSameOwner(
        _ previous: NativeSpaceAccessRecord?, link: NativeSharingInvitationLink, held: NativeSyncVault?,
        sharedZone: NativeSharedZone
    ) throws {
        guard let joined = previous?.sharedZone else { return }
        let sameKey = joined != sharedZone || held?.shareOwnerKey ?? link.ownerKey == link.ownerKey
        guard joined.owner == sharedZone.owner, sameKey else { throw NativeSharingError.mismatch }
    }

    func storeJoinedKeys(
        _ keys: [Int: NativeSyncKey], link: NativeSharingInvitationLink, previous: NativeSharedZone?,
        sharedZone: NativeSharedZone
    ) async throws {
        let state = try await services.state.read(spaceID: link.spaceID)
        if state == nil || (previous != nil && previous != sharedZone) {
            try await services.state.save(state?.restarted(salt: nil) ?? .init(), spaceID: link.spaceID)
        }
        var vault = try await services.keys.vault(spaceID: link.spaceID) ?? NativeSyncVault(spaceID: link.spaceID)
        if try await services.keys.grantKey(spaceID: link.spaceID) == nil {
            try await services.keys.saveGrantKey(try services.crypto.newGrantKey(), spaceID: link.spaceID)
        }
        vault.enterShared(keys, from: link, member: try services.crypto.newMemberKey())
        try await services.keys.write(vault)
    }

    func rollbackJoin(
        _ link: NativeSharingInvitationLink, previous: NativeSpaceAccessRecord?, vault: NativeSyncVault?
    ) async {
        do {
            if var vault {
                vault.follow(try await services.keys.vault(spaceID: link.spaceID))
                try await services.keys.write(vault)
            } else {
                try await services.keys.remove(spaceID: link.spaceID)
            }
            if let previous {
                try services.access.save(previous)
            } else {
                try await services.state.remove(spaceID: link.spaceID, deletingBook: false)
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
