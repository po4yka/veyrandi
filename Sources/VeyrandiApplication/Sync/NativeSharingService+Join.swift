public import Foundation

extension NativeSharingService {
    public func join(_ link: NativeSharingInvitationLink, localBook: Bool, at instant: Date) async throws {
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
                try await storeJoinedKeys(key, grant: grant, link: link)
            } catch {
                await rollbackJoin(link, previous: previous, hasKey: hasKey)
                throw error
            }
        } catch {
            if !preview.accepted { await leaveAfterFailedJoin(link, sharedZone: sharedZone) }
            throw map(error)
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
        _ key: NativeSyncKey, grant: NativeShareGrant, link: NativeSharingInvitationLink
    ) async throws {
        try await services.keys.save(key, kit: link.secret)
        for (epoch, record) in grant.keys where epoch > 1 {
            try await services.keys.saveEpochKey(
                try open(record, epoch: epoch, with: link.secret), epoch: epoch, spaceID: link.spaceID)
        }
        if try await services.state.read(spaceID: link.spaceID) == nil {
            try await services.state.save(.init(), spaceID: link.spaceID)
        }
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
