import Foundation
public import VeyrandiCore

extension NativeSharingService {
    public func currentParticipantID(spaceID: SpaceID) async throws -> String? {
        guard let record = try readAccess(spaceID), record.standing == .active else { return nil }
        return try await services.authority.participants(spaceID: spaceID, sharedZone: record.sharedZone)
            .first { $0.accepted && $0.isCurrentUser }?.id
    }

    func openTerms(
        _ grant: NativeShareGrant, secret: NativeSyncRecoveryKit, spaceID: SpaceID, invitationID: UUID
    ) throws -> (role: NativeSpaceRole, expiresAt: Date) {
        do {
            let envelope = try NativeSyncEnvelope(
                header: termsHeader(spaceID: spaceID, invitationID: invitationID), sealed: grant.sealedTerms)
            let plain = try services.crypto.open(envelope, key: try services.crypto.termsKey(of: secret))
            let terms = try JSONDecoder().decode(Terms.self, from: plain)
            return (terms.role, Date(timeIntervalSince1970: terms.expiresAt))
        } catch { throw NativeSharingError.mismatch }
    }

    func open(_ record: NativeSyncKeyRecord, epoch: Int, with secret: NativeSyncRecoveryKit) throws -> NativeSyncKey {
        do {
            return try services.crypto.open(record, epoch: epoch, with: secret)
        } catch { throw NativeSharingError.mismatch }
    }

    @discardableResult
    func reconcileGrants(spaceID: SpaceID, at instant: Date) async throws -> Bool {
        guard let kit = try await services.keys.kit(spaceID: spaceID),
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)
        else { return false }
        guard !directory.grants.isEmpty else { return true }
        let people = try await services.authority.participants(spaceID: spaceID, sharedZone: nil)
        var departed: Set<UUID> = []
        var expired: [(id: UUID, participantID: String)] = []
        for (id, grant) in directory.grants {
            guard let opened = openOwnerPart(grant, id: id, kit: kit) else { continue }
            guard let person = people.first(where: { $0.id == opened.participantID }) else {
                departed.insert(id)
                continue
            }
            if instant >= opened.expiresAt, !person.accepted { expired.append((id, opened.participantID)) }
        }
        if !departed.isEmpty { try await rotate(spaceID: spaceID, removing: departed) }
        guard !expired.isEmpty else { return true }
        for item in expired { try await services.authority.removeParticipant(item.participantID, spaceID: spaceID) }
        try await updateDirectory(spaceID) { directory in
            for item in expired { directory.grants[item.id] = nil }
        }
        return true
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
        guard try await services.state.read(spaceID: spaceID) != nil,
            let kit = try await services.keys.kit(spaceID: spaceID)
        else { throw NativeSharingError.syncRequired }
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
