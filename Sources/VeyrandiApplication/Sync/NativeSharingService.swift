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
    static let replyFormat = "veyrandi-share-reply-1"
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
            let grants = kit.map { kit in
                (directory?.grants ?? [:]).compactMap { id, grant in
                    openOwnerPart(grant, id: id, kit: kit).map { (id: id, owner: $0) }
                }
            }
            let devices = Dictionary(grouping: grants ?? [], by: \.owner.participantID).mapValues(\.count)
            let invitations = (grants ?? []).compactMap { id, owner -> NativeSharingOverview.Invitation? in
                guard owner.deviceKey == nil, let person = everyone.first(where: { $0.id == owner.participantID }),
                    !person.accepted || devices[person.id, default: 0] > 1
                else { return nil }
                return .init(
                    id: id, participantID: person.id, name: person.name, role: person.role, expiresAt: owner.expiry)
            }
            let granted = grants.map { Set($0.map(\.owner.participantID)) }
            return .init(
                role: record.role, members: others, invitations: invitations.sorted { $0.expiresAt < $1.expiresAt },
                needsInvitation: granted.map { Set(others.map(\.id)).subtracting($0) } ?? [])
        }
    }

    public func invite(
        _ contact: NativeSharingContact, role: NativeSpaceRole, bookName: String, spaceID: SpaceID, at instant: Date
    ) async throws -> NativeSharingInvitationLink {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        guard NativeSpaceRole.invitable.contains(role) else { throw NativeSharingError.notAllowed }
        _ = try await ownerKit(spaceID)
        let person = try await mapped {
            try await services.authority.addParticipant(contact, role: role, spaceID: spaceID)
        }
        do {
            return try await issueLink(to: person, role: role, bookName: bookName, spaceID: spaceID, at: instant)
        } catch {
            do {
                try await services.authority.removeParticipant(person, spaceID: spaceID)
            } catch {
                NativeFailureLog.record("Invitation participant cleanup", error)
            }
            throw error
        }
    }

    public func inviteDevice(
        of participantID: String, bookName: String, spaceID: SpaceID, at instant: Date
    ) async throws -> NativeSharingInvitationLink {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        let person = try await mapped {
            try await services.authority.participants(spaceID: spaceID, sharedZone: nil)
                .first { $0.id == participantID && $0.accepted && $0.role != .owner }
        }
        guard let person else { throw NativeSharingError.notAllowed }
        return try await issueLink(to: person.id, role: person.role, bookName: bookName, spaceID: spaceID, at: instant)
    }

    private func issueLink(
        to participantID: String, role: NativeSpaceRole, bookName: String, spaceID: SpaceID, at instant: Date
    ) async throws -> NativeSharingInvitationLink {
        let kit = try await ownerKit(spaceID)
        let id = UUID()
        let expiresAt = instant.addingTimeInterval(Self.invitationLifetime)
        try validateTerms(role: role, spaceID: spaceID, invitationID: id, at: instant, expiresAt: expiresAt)
        let secret = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let owner = NativeShareOwnerPart(
            participantID: participantID, expiresAt: expiresAt.timeIntervalSince1970, recipient: .link(secret.code))
        let terms = try sealedTerms(role: role, expiresAt: expiresAt, invitationID: id, secret: secret)
        try await mapped {
            _ = try await refreshOwnerKeys(spaceID: spaceID)
            try await updateDirectory(spaceID) { directory in
                let keys = try await bookKeys(in: directory, kit: kit)
                directory.grants[id] = .init(
                    sealedOwner: try sealed(owner, invitationID: id, kit: kit),
                    access: .link(terms: terms, keys: try sealed(keys, with: secret)))
            }
        }
        let urls: (shareURL: URL, replyURL: URL)
        do {
            urls = try await services.authority.openReply(
                invitationID: id, participantID: participantID, spaceID: spaceID)
        } catch {
            do {
                try await updateDirectory(spaceID) { $0.grants[id] = nil }
            } catch {
                NativeFailureLog.record("Invitation grant cleanup", error)
            }
            throw map(error)
        }
        if try services.access.read(spaceID: spaceID) == nil {
            try services.access.save(.init(spaceID: spaceID, role: .owner, issuedAt: instant))
        }
        return .init(
            invitationID: id, shareURL: urls.shareURL, replyURL: urls.replyURL, secret: secret,
            ownerKey: try services.crypto.shareOwnerKey(of: kit), bookName: bookName, role: role, expiresAt: expiresAt)
    }

    public func revoke(invitationID: UUID, spaceID: SpaceID, at instant: Date) async throws {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        let kit = try await ownerKit(spaceID)
        try await mapped {
            let grants = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)?.grants ?? [:]
            guard let opened = grants[invitationID].flatMap({ openOwnerPart($0, id: invitationID, kit: kit) })
            else { return }
            let accepted = try await services.authority.participants(spaceID: spaceID, sharedZone: nil)
                .contains { $0.id == opened.participantID && $0.accepted }
            guard !accepted else {
                let hasOtherDevice = grants.contains { id, grant in
                    id != invitationID && openOwnerPart(grant, id: id, kit: kit)?.participantID == opened.participantID
                }
                if hasOtherDevice {
                    try await rotate(spaceID: spaceID, removing: [invitationID], at: instant)
                } else {
                    try await remove(participantID: opened.participantID, spaceID: spaceID, at: instant)
                }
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
            try await rotate(spaceID: spaceID, removing: Set(grants.keys), at: instant)
        }
    }

    public func preview(_ link: NativeSharingInvitationLink, at instant: Date) async throws -> NativeSharePreview {
        let preview = try await mapped { try await services.authority.preview(shareURL: link.shareURL) }
        guard instant < link.expiresAt else { throw NativeSharingError.expired }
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
            try await rotate(spaceID: spaceID, removing: [], at: instant)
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
}
