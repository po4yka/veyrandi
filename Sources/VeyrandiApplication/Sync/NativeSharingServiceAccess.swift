import Foundation
public import VeyrandiCore

extension NativeSharingService {
    public func currentParticipantID(spaceID: SpaceID) async throws -> String? {
        guard let record = try readAccess(spaceID), record.standing == .active else { return nil }
        return try await services.authority.participants(spaceID: spaceID, sharedZone: record.sharedZone)
            .first { $0.accepted && $0.isCurrentUser }?.id
    }

    func openTerms(
        _ sealed: Data, secret: NativeSyncRecoveryKit, invitationID: UUID
    ) throws -> (role: NativeSpaceRole, expiresAt: Date) {
        do {
            let envelope = try NativeSyncEnvelope(
                header: termsHeader(spaceID: secret.spaceID, invitationID: invitationID), sealed: sealed)
            let plain = try services.crypto.open(envelope, key: try services.crypto.termsKey(of: secret))
            let terms = try JSONDecoder().decode(Terms.self, from: plain)
            return (terms.role, Date(timeIntervalSince1970: terms.expiresAt))
        } catch { throw NativeSharingError.mismatch }
    }

    func openKeys(_ sealed: NativeSyncGrant, link: NativeSharingInvitationLink) throws -> [Int: NativeSyncKey] {
        do {
            return try services.crypto.openKeys(
                sealed, with: try services.crypto.invitationKey(of: link.secret), invitationID: link.invitationID,
                ownerKey: link.ownerKey, spaceID: link.spaceID)
        } catch { throw NativeSharingError.mismatch }
    }

    func validateTerms(
        role: NativeSpaceRole, spaceID: SpaceID, invitationID: UUID, at instant: Date, expiresAt: Date
    ) throws {
        let inviter = try readAccess(spaceID) ?? .init(spaceID: spaceID, role: .owner, issuedAt: instant)
        let parts = try inviter.grant()
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: instant)
        let invitation = try SpaceInvitation(
            id: .init(invitationID), metadata: metadata,
            terms: .init(
                inviter: .init(spaceID: spaceID, id: parts.member.id), permissions: role.permissions,
                validity: .init(issuedAt: instant, expiresAt: expiresAt)))
        try invitation.validate(
            inviter: parts.member, inviterGrant: parts.grant, accepting: .init(), accessRevision: parts.revision,
            at: max(instant, inviter.issuedAt))
    }

    func requireOwner(_ spaceID: SpaceID, instant: Date, permission: SpacePermission) throws {
        guard let record = try readAccess(spaceID) else { return }
        guard record.allows(permission, at: instant) else { throw NativeSharingError.notAllowed }
    }

    func ownerKit(_ spaceID: SpaceID) async throws -> NativeSyncRecoveryKit {
        guard try await services.state.read(spaceID: spaceID) != nil, let kit = try await currentKit(spaceID)
        else { throw NativeSharingError.syncRequired }
        return kit
    }

    func currentKit(_ spaceID: SpaceID) async throws -> NativeSyncRecoveryKit? {
        guard let vault = try await services.keys.vault(spaceID: spaceID), let kit = try vault.kit(),
            let copy = vault.lastCopy, try await services.authority.isCurrentCopy(salt: copy.salt, spaceID: spaceID)
        else { return nil }
        return kit
    }

    func readAccess(_ spaceID: SpaceID) throws -> NativeSpaceAccessRecord? {
        do { return try services.access.read(spaceID: spaceID) } catch { throw NativeSpaceAccessError.accessUnknown }
    }

    func mapped<Value>(_ work: () async throws -> Value) async throws -> Value {
        do { return try await work() } catch { throw map(error) }
    }

    func map(_ error: any Error) -> any Error {
        if error is NativeSharingError || error is NativeSpaceAccessError || error is CancellationError { return error }
        if let error = error as? NativeSyncError, error == .accountUnavailable {
            return NativeSharingError.accountUnavailable
        }
        return NativeSharingError.transport
    }
}
