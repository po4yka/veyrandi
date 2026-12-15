public import Foundation
public import VeyrandiCore

public actor NativeSharingService: NativeSyncAccessPreparing {
    public struct Services: Sendable {
        let authority: any NativeSharingAuthority
        let crypto: any NativeSyncCrypto
        let keys: any NativeSyncKeyStore
        let state: any NativeSyncStateStore
        let access: any NativeSpaceAccessStore

        public init(
            authority: any NativeSharingAuthority, crypto: any NativeSyncCrypto, keys: any NativeSyncKeyStore,
            state: any NativeSyncStateStore, access: any NativeSpaceAccessStore
        ) {
            self.authority = authority
            self.crypto = crypto
            self.keys = keys
            self.state = state
            self.access = access
        }
    }

    public static let invitationLifetime: TimeInterval = 7 * 24 * 60 * 60
    static let termsFormat = "veyrandi-share-terms-1"
    static let ownerFormat = "veyrandi-share-owner-1"
    let services: Services

    public init(services: Services) {
        self.services = services
    }

    public func overview(spaceID: SpaceID, at instant: Date) async throws -> NativeSharingOverview {
        guard let record = try readAccess(spaceID) else { return .privateBook }
        guard record.standing == .active else {
            return .init(role: record.role, members: [], invitations: [])
        }
        return try await mapped {
            if !record.isMember { try await reconcileGrants(spaceID: spaceID, at: instant) }
            let everyone = try await services.authority.participants(spaceID: spaceID, sharedZone: record.sharedZone)
            let others = everyone.filter { $0.accepted && !$0.isCurrentUser && (record.isMember || $0.role != .owner) }
                .sorted { ($0.name ?? "") < ($1.name ?? "") }
            if record.isMember { return .init(role: record.role, members: others, invitations: []) }
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)
            let kit = try await services.keys.kit(spaceID: spaceID)
            let invitations = (directory?.grants ?? [:]).compactMap { id, grant -> NativeSharingOverview.Invitation? in
                guard let kit, let opened = openOwnerPart(grant, id: id, kit: kit),
                    let person = everyone.first(where: { $0.id == opened.participantID }), !person.accepted
                else { return nil }
                return .init(
                    id: id, participantID: person.id, name: person.name, role: person.role,
                    expiresAt: opened.expiresAt)
            }
            return .init(
                role: record.role, members: others,
                invitations: invitations.sorted { $0.expiresAt < $1.expiresAt })
        }
    }

    public func invite(
        _ contact: NativeSharingContact, role: NativeSpaceRole, bookName: String, spaceID: SpaceID, at instant: Date
    ) async throws -> NativeSharingInvitationLink {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        guard NativeSpaceRole.invitable.contains(role) else { throw NativeSharingError.notAllowed }
        let kit = try await ownerKit(spaceID)
        let invitationID = UUID()
        let expiresAt = instant.addingTimeInterval(Self.invitationLifetime)
        try validateTerms(role: role, spaceID: spaceID, invitationID: invitationID, at: instant, expiresAt: expiresAt)
        _ = try await mapped { try await refreshOwnerKeys(spaceID: spaceID) }
        let secret = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let (person, url) = try await mapped {
            try await services.authority.addParticipant(contact, role: role, spaceID: spaceID)
        }
        do {
            let grant = try await sealedGrant(
                id: invitationID, participantID: person, secret: secret, kit: kit, role: role, expiresAt: expiresAt,
                spaceID: spaceID)
            try await updateDirectory(spaceID) { directory in
                var complete = grant
                for (epoch, sealed) in directory.epochs where complete.keys[epoch] == nil {
                    guard let key = openedKey(sealed, epoch: epoch, with: kit) else { continue }
                    complete.keys[epoch] = try services.crypto.seal(key, epoch: epoch, with: secret)
                }
                directory.grants[invitationID] = complete
            }
        } catch {
            do {
                try await services.authority.removeParticipant(person, spaceID: spaceID)
            } catch {
                NativeFailureLog.record("Invitation participant cleanup", error)
            }
            throw map(error)
        }
        if try services.access.read(spaceID: spaceID) == nil {
            try services.access.save(.init(spaceID: spaceID, role: .owner, issuedAt: instant))
        }
        return .init(
            invitationID: invitationID, shareURL: url, secret: secret, bookName: bookName, role: role,
            expiresAt: expiresAt)
    }

    public func revoke(invitationID: UUID, spaceID: SpaceID, at instant: Date) async throws {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        let kit = try await ownerKit(spaceID)
        try await mapped {
            guard
                let grant = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)?
                    .grants[invitationID], let opened = openOwnerPart(grant, id: invitationID, kit: kit)
            else { return }
            let accepted = try await services.authority.participants(spaceID: spaceID, sharedZone: nil)
                .contains { $0.id == opened.participantID && $0.accepted }
            guard !accepted else {
                try await remove(participantID: opened.participantID, spaceID: spaceID, at: instant)
                return
            }
            try await services.authority.removeParticipant(opened.participantID, spaceID: spaceID)
            try await updateDirectory(spaceID) { $0.grants[invitationID] = nil }
        }
    }

    public func setRole(
        _ role: NativeSpaceRole, participantID: String, spaceID: SpaceID, at instant: Date
    ) async throws {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        guard NativeSpaceRole.invitable.contains(role) else { throw NativeSharingError.notAllowed }
        try await mapped {
            guard
                try await services.authority.participants(spaceID: spaceID, sharedZone: nil)
                    .contains(where: { $0.id == participantID && $0.accepted && $0.role != .owner })
            else { throw NativeSharingError.notAllowed }
            try await services.authority.setRole(role, participantID: participantID, spaceID: spaceID)
        }
    }

    public func remove(participantID: String, spaceID: SpaceID, at instant: Date) async throws {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        let kit = try await ownerKit(spaceID)
        try await mapped {
            try await services.authority.removeParticipant(participantID, spaceID: spaceID)
            var record =
                try services.access.read(spaceID: spaceID) ?? .init(spaceID: spaceID, role: .owner, issuedAt: instant)
            record.rotationPending = true
            record.generation += 1
            try services.access.save(record)
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)
            let grants = (directory?.grants ?? [:]).filter { id, grant in
                openOwnerPart(grant, id: id, kit: kit)?.participantID == participantID
            }
            try await rotate(spaceID: spaceID, removing: Set(grants.keys))
        }
    }

    public func preview(_ link: NativeSharingInvitationLink, at instant: Date) async throws -> NativeSharePreview {
        let preview = try await mapped { try await services.authority.preview(shareURL: link.shareURL) }
        guard preview.accepted || instant < link.expiresAt else { throw NativeSharingError.expired }
        guard preview.accepted || preview.role == link.role else { throw NativeSharingError.mismatch }
        return preview
    }
}

extension NativeSharingService {
    public func leave(spaceID: SpaceID, at instant: Date) async throws {
        guard let started = try readAccess(spaceID), let sharedZone = started.sharedZone, started.standing == .active
        else {
            throw NativeSharingError.notAllowed
        }
        try await mapped { try await services.authority.leave(spaceID: spaceID, sharedZone: sharedZone) }
        guard var record = try readAccess(spaceID), record.memberID == started.memberID else { return }
        record.standing = .left
        record.generation += 1
        try services.access.save(record)
    }

    public func acknowledgeChange(spaceID: SpaceID) throws {
        guard var record = try readAccess(spaceID) else { return }
        record.change = nil
        try services.access.save(record)
    }

    public func access(spaceID: SpaceID) throws -> NativeSpaceAccessRecord? { try readAccess(spaceID) }

    public func prepareSync(spaceID: SpaceID, at instant: Date) async throws -> Bool {
        if var record = try services.access.read(spaceID: spaceID) {
            guard record.standing != .left else { throw NativeSyncError.accessEnded }
            if let sharedZone = record.sharedZone {
                return try await prepareMember(&record, sharedZone: sharedZone, at: instant)
            }
        }
        let hasDirectory = try await reconcileGrants(spaceID: spaceID, at: instant)
        if try services.access.read(spaceID: spaceID)?.rotationPending == true {
            try await rotate(spaceID: spaceID, removing: [])
        } else if !hasDirectory {
            return true
        }
        return try await refreshOwnerKeys(spaceID: spaceID)
    }

    private func prepareMember(
        _ record: inout NativeSpaceAccessRecord, sharedZone: NativeSharedZone, at instant: Date
    ) async throws -> Bool {
        let role = try await services.authority.currentRole(spaceID: record.spaceID, sharedZone: sharedZone)
        guard let current = try services.access.read(spaceID: record.spaceID),
            current.memberID == record.memberID, current.standing != .left
        else { throw NativeSyncError.accessEnded }
        record = current
        guard let role else {
            if record.standing == .active {
                record.change = .init(previousRole: record.role, changedAt: instant)
                record.standing = .removed
                record.generation += 1
                try services.access.save(record)
            }
            throw NativeSyncError.accessEnded
        }
        if role != record.role || record.standing != .active {
            record.change = .init(previousRole: record.role, changedAt: instant)
            record.role = role
            record.standing = .active
            record.generation += 1
            try services.access.save(record)
        }
        let hasCurrentKey = try await refreshMemberKeys(record, sharedZone: sharedZone)
        guard let after = try services.access.read(spaceID: record.spaceID), after.memberID == record.memberID,
            after.standing == .active
        else { throw NativeSyncError.accessEnded }
        return after.canWrite && hasCurrentKey
    }

    public func isMember(spaceID: SpaceID) throws -> Bool { try readAccess(spaceID)?.isMember ?? false }

    public func refreshKeys(spaceID: SpaceID) async throws {
        if let record = try services.access.read(spaceID: spaceID), let sharedZone = record.sharedZone {
            try await refreshMemberKeys(record, sharedZone: sharedZone)
        } else {
            try await refreshOwnerKeys(spaceID: spaceID)
        }
    }
}
