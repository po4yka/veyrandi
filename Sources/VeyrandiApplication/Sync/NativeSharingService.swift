public import Foundation
public import VeyrandiCore

/// Members, invitations and access of one device. It keeps three rules:
/// CloudKit decides who reaches the zone; each link secret opens only the keys of one invitation; and a removal
/// rotates the book key, so later records do not open with a key that the removed person kept.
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
    private static let termsFormat = "veyrandi-share-terms-1"
    private static let ownerFormat = "veyrandi-share-owner-1"
    private let services: Services

    public init(services: Services) {
        self.services = services
    }

    // MARK: Owner

    public func overview(spaceID: SpaceID, at instant: Date) async throws -> NativeSharingOverview {
        guard let record = try readAccess(spaceID) else { return .privateBook }
        guard record.standing == .active, !record.isMember else {
            return .init(role: record.role, members: [], invitations: [])
        }
        return try await mapped {
            try await reconcileGrants(spaceID: spaceID, at: instant)
            let everyone = try await services.authority.participants(spaceID: spaceID)
            let directory = try await services.authority.directory(spaceID: spaceID, zoneOwner: nil)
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
                role: record.role, members: everyone.filter(\.accepted).sorted { ($0.name ?? "") < ($1.name ?? "") },
                invitations: invitations.sorted { $0.expiresAt < $1.expiresAt })
        }
    }

    /// iCloud adds the person first, because the grant names them. If the grant cannot be saved, they leave the share
    /// again, so nobody stays on a share without keys.
    public func invite(
        _ contact: NativeSharingContact, role: NativeSpaceRole, bookName: String, spaceID: SpaceID, at instant: Date
    ) async throws -> NativeSharingInvitationLink {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        guard NativeSpaceRole.invitable.contains(role) else { throw NativeSharingError.notAllowed }
        let kit = try await ownerKit(spaceID)
        let invitationID = UUID()
        let expiresAt = instant.addingTimeInterval(Self.invitationLifetime)
        try validateTerms(role: role, spaceID: spaceID, invitationID: invitationID, at: instant, expiresAt: expiresAt)
        // A stale device must not grant fewer keys than the book has.
        try await mapped { try await refreshOwnerKeys(spaceID: spaceID) }
        let secret = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let (person, url) = try await mapped {
            try await services.authority.addParticipant(contact, role: role, spaceID: spaceID)
        }
        do {
            let grant = try await sealedGrant(
                id: invitationID, participantID: person, secret: secret, kit: kit, role: role, expiresAt: expiresAt,
                spaceID: spaceID)
            try await updateDirectory(spaceID) { $0.grants[invitationID] = grant }
        } catch {
            try? await services.authority.removeParticipant(person, spaceID: spaceID)
            throw map(error)
        }
        if try services.access.read(spaceID: spaceID) == nil {
            try services.access.save(.init(spaceID: spaceID, role: .owner, issuedAt: instant))
        }
        return .init(
            invitationID: invitationID, shareURL: url, secret: secret, bookName: bookName, role: role,
            expiresAt: expiresAt)
    }

    /// A pending invitation ends without a rotation, because its person never had a key. A person who accepted after
    /// the page loaded holds the key, so their invitation ends as a removal.
    public func revoke(invitationID: UUID, spaceID: SpaceID, at instant: Date) async throws {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        let kit = try await ownerKit(spaceID)
        try await mapped {
            guard let grant = try await services.authority.directory(spaceID: spaceID, zoneOwner: nil)?
                .grants[invitationID], let opened = openOwnerPart(grant, id: invitationID, kit: kit)
            else { return }
            let accepted = try await services.authority.participants(spaceID: spaceID)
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
        try await mapped { try await services.authority.setRole(role, participantID: participantID, spaceID: spaceID) }
    }

    /// iCloud access ends first. The rotation then runs, and it runs again before the next sync if it fails here.
    public func remove(participantID: String, spaceID: SpaceID, at instant: Date) async throws {
        try requireOwner(spaceID, instant: instant, permission: .invite)
        let kit = try await ownerKit(spaceID)
        try await mapped {
            try await services.authority.removeParticipant(participantID, spaceID: spaceID)
            guard var record = try services.access.read(spaceID: spaceID) else { return }
            record.rotationPending = true
            try services.access.save(record)
            let directory = try await services.authority.directory(spaceID: spaceID, zoneOwner: nil)
            let grants = (directory?.grants ?? [:]).filter { id, grant in
                openOwnerPart(grant, id: id, kit: kit)?.participantID == participantID
            }
            try await rotate(spaceID: spaceID, removing: Set(grants.keys))
        }
    }

    // MARK: Recipient

    public func preview(_ link: NativeSharingInvitationLink, at instant: Date) async throws -> NativeSharePreview {
        let preview = try await mapped { try await services.authority.preview(shareURL: link.shareURL) }
        guard preview.accepted || instant < link.expiresAt else { throw NativeSharingError.expired }
        guard preview.accepted || preview.role == link.role else { throw NativeSharingError.mismatch }
        return preview
    }

    /// Joins the book in the link. Keys and the access record are saved only after iCloud accepted the person and the
    /// sealed terms opened, so an expired or revoked invitation leaves this device as it was. A private book of this
    /// person is not touched: the shared book has its own space. Sync progress of an earlier membership stays, so
    /// held commands survive and a rejoin does not upload the journal again.
    public func join(_ link: NativeSharingInvitationLink, at instant: Date) async throws {
        let previous = try readAccess(link.spaceID)
        let hasKey = try await services.keys.key(spaceID: link.spaceID) != nil
        if let previous {
            guard previous.standing != .active || !hasKey else { throw NativeSharingError.alreadyJoined }
        } else if hasKey {
            throw NativeSharingError.alreadyJoined
        }
        let preview = try await preview(link, at: instant)
        let zoneOwner = try await mapped { try await services.authority.accept(shareURL: link.shareURL) }
        do {
            let directory = try await services.authority.directory(spaceID: link.spaceID, zoneOwner: zoneOwner)
            guard let grant = directory?.grants[link.invitationID] else { throw NativeSharingError.revoked }
            let terms = try openTerms(grant, secret: link.secret, spaceID: link.spaceID, invitationID: link.invitationID)
            guard preview.accepted || instant < terms.expiresAt else { throw NativeSharingError.expired }
            guard preview.accepted || terms.role == preview.role else { throw NativeSharingError.mismatch }
            guard let base = grant.keys[1] else { throw NativeSharingError.revoked }
            let key = try open(base, with: link.secret)
            try services.access.save(
                .init(
                    spaceID: link.spaceID, role: preview.role, issuedAt: instant, zoneOwner: zoneOwner,
                    invitationID: link.invitationID))
            do {
                try await services.keys.save(key, kit: link.secret)
                for (epoch, record) in grant.keys where epoch > 1 {
                    try await services.keys.saveEpochKey(
                        try open(record, with: link.secret), epoch: epoch, spaceID: link.spaceID)
                }
                if try await services.state.read(spaceID: link.spaceID) == nil {
                    try await services.state.save(.init(), spaceID: link.spaceID)
                }
            } catch {
                if !hasKey { try? await services.keys.remove(spaceID: link.spaceID) }
                // A former member stays denied: without a record the book would read as private and writable.
                if let previous {
                    try? services.access.save(previous)
                } else {
                    try? services.access.remove(spaceID: link.spaceID)
                }
                throw error
            }
        } catch {
            // iCloud accepted the person, but this device will not use the book.
            try? await services.authority.leave(spaceID: link.spaceID, zoneOwner: zoneOwner)
            throw map(error)
        }
    }

    /// iCloud access ends. The local copy stays readable, and waiting commands stay listed as work that was not
    /// delivered. The owner's book and this person's private books do not change. The keys stay until the book leaves
    /// this device: a person who held them cannot unlearn them, so the owner's rotation is what protects later records.
    public func leave(spaceID: SpaceID, at instant: Date) async throws {
        guard var record = try readAccess(spaceID), let zoneOwner = record.zoneOwner, record.standing == .active else {
            throw NativeSharingError.notAllowed
        }
        try await mapped { try await services.authority.leave(spaceID: spaceID, zoneOwner: zoneOwner) }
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

    // MARK: Sync

    public func prepareSync(spaceID: SpaceID, at instant: Date) async throws -> Bool {
        // The owner's other devices have no access record, and they must not seal under a key that a removal retired.
        guard var record = try services.access.read(spaceID: spaceID) else {
            try await refreshOwnerKeys(spaceID: spaceID)
            return true
        }
        guard record.standing != .left else { throw NativeSyncError.accessEnded }
        guard let zoneOwner = record.zoneOwner else {
            try await reconcileGrants(spaceID: spaceID, at: instant)
            if try services.access.read(spaceID: spaceID)?.rotationPending == true {
                try await rotate(spaceID: spaceID, removing: [])
            }
            try await refreshOwnerKeys(spaceID: spaceID)
            return true
        }
        return try await prepareMember(&record, zoneOwner: zoneOwner, at: instant)
    }

    /// A removal is rechecked at each sync, because an absent zone can also mean another signed-in account. No key
    /// leaves on removal, so a person whose access returns continues without a new invitation.
    private func prepareMember(
        _ record: inout NativeSpaceAccessRecord, zoneOwner: String, at instant: Date
    ) async throws -> Bool {
        guard let role = try await services.authority.currentRole(spaceID: record.spaceID, zoneOwner: zoneOwner) else {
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
        try await refreshMemberKeys(record, zoneOwner: zoneOwner)
        return record.canWrite
    }

    /// Fetches keys of a newer epoch that a sync found.
    public func refreshKeys(spaceID: SpaceID) async throws {
        if let record = try services.access.read(spaceID: spaceID), let zoneOwner = record.zoneOwner {
            try await refreshMemberKeys(record, zoneOwner: zoneOwner)
        } else {
            try await refreshOwnerKeys(spaceID: spaceID)
        }
    }

    // MARK: Keys

    /// Writes the directory only over the version that it read. A loser reads again, so two devices never publish
    /// different keys for one epoch, and a key is kept on this device only after iCloud took it.
    private func updateDirectory(
        _ spaceID: SpaceID, _ change: (inout NativeShareDirectory) async throws -> Void
    ) async throws {
        for attempt in 0..<4 {
            var directory = try await services.authority.directory(spaceID: spaceID, zoneOwner: nil) ?? .init()
            try await change(&directory)
            do {
                try await services.authority.saveDirectory(directory, spaceID: spaceID)
                return
            } catch NativeSharingError.directoryChanged where attempt < 3 {
                continue
            }
        }
    }

    private func rotate(spaceID: SpaceID, removing removed: Set<UUID>) async throws {
        let kit = try await ownerKit(spaceID)
        let known = try await services.keys.epochKeys(spaceID: spaceID)
        var rotated: (key: NativeSyncKey, epoch: Int)?
        try await updateDirectory(spaceID) { directory in
            for id in removed { directory.grants[id] = nil }
            // An overwrite of this record can drop epochs that this device still holds.
            for (epoch, key) in known where directory.epochs[epoch] == nil {
                directory.epochs[epoch] = try services.crypto.seal(key, with: kit)
            }
            let epoch = (Array(directory.epochs.keys) + [1]).max().map { $0 + 1 } ?? 2
            let key = try services.crypto.newKey()
            directory.epochs[epoch] = try services.crypto.seal(key, with: kit)
            for (id, grant) in directory.grants {
                // A grant that fails authentication was forged. Its person needs a new invitation.
                guard let opened = openOwnerPart(grant, id: id, kit: kit) else {
                    directory.grants[id] = nil
                    continue
                }
                directory.grants[id]?.keys[epoch] = try services.crypto.seal(key, with: opened.secret)
            }
            rotated = (key, epoch)
        }
        if let rotated { try await services.keys.saveEpochKey(rotated.key, epoch: rotated.epoch, spaceID: spaceID) }
        if var record = try services.access.read(spaceID: spaceID) {
            record.rotationPending = false
            try services.access.save(record)
        }
    }

    private func refreshOwnerKeys(spaceID: SpaceID) async throws {
        guard let kit = try await services.keys.kit(spaceID: spaceID),
            let directory = try await services.authority.directory(spaceID: spaceID, zoneOwner: nil)
        else { return }
        let known = try await services.keys.epochKeys(spaceID: spaceID)
        for (epoch, record) in directory.epochs where known[epoch] == nil {
            guard let key = try? services.crypto.open(record, with: kit) else { continue }
            try await services.keys.saveEpochKey(key, epoch: epoch, spaceID: spaceID)
        }
    }

    private func refreshMemberKeys(_ record: NativeSpaceAccessRecord, zoneOwner: String) async throws {
        guard let invitation = record.invitationID, let secret = try await services.keys.kit(spaceID: record.spaceID),
            let directory = try await services.authority.directory(spaceID: record.spaceID, zoneOwner: zoneOwner),
            let grant = directory.grants[invitation]
        else { return }
        let known = try await services.keys.epochKeys(spaceID: record.spaceID)
        for (epoch, sealed) in grant.keys where epoch > 1 && known[epoch] == nil {
            // A forged record fails authentication and changes no key.
            guard let key = try? services.crypto.open(sealed, with: secret) else { continue }
            try await services.keys.saveEpochKey(key, epoch: epoch, spaceID: record.spaceID)
        }
    }

    private func sealedGrant(
        id: UUID, participantID: String, secret: NativeSyncRecoveryKit, kit: NativeSyncRecoveryKit,
        role: NativeSpaceRole, expiresAt: Date, spaceID: SpaceID
    ) async throws -> NativeShareGrant {
        guard let base = try await services.keys.key(spaceID: spaceID) else { throw NativeSharingError.syncRequired }
        var keys = [1: try services.crypto.seal(base, with: secret)]
        for (epoch, key) in try await services.keys.epochKeys(spaceID: spaceID) {
            keys[epoch] = try services.crypto.seal(key, with: secret)
        }
        let terms = try JSONEncoder().encode(Terms(role: role, expiresAt: expiresAt.timeIntervalSince1970))
        let sealedTerms = try services.crypto.seal(
            terms, header: termsHeader(spaceID: spaceID, invitationID: id), key: try .init(bytes: secret.code))
        let owner = OwnerPart(
            participantID: participantID, secret: secret.code, expiresAt: expiresAt.timeIntervalSince1970)
        let sealedOwner = try services.crypto.seal(
            try JSONEncoder().encode(owner), header: ownerHeader(spaceID: spaceID, invitationID: id),
            key: try .init(bytes: kit.code))
        return .init(sealedOwner: sealedOwner.sealed, sealedTerms: sealedTerms.sealed, keys: keys)
    }

    private struct Terms: Codable {
        let role: NativeSpaceRole
        let expiresAt: TimeInterval
    }

    /// Only the recovery kit opens this part, and it is bound to its invitation. An editor can overwrite the record but
    /// cannot point a grant at another person, reuse a secret, or extend an expiry.
    private struct OwnerPart: Codable {
        let participantID: String
        let secret: Data
        let expiresAt: TimeInterval
    }

    private func termsHeader(spaceID: SpaceID, invitationID: UUID) -> NativeSyncHeader {
        .init(spaceID: spaceID, objectID: invitationID, format: Self.termsFormat)
    }

    private func ownerHeader(spaceID: SpaceID, invitationID: UUID) -> NativeSyncHeader {
        .init(spaceID: spaceID, objectID: invitationID, format: Self.ownerFormat)
    }

    /// Nil when authentication fails.
    private func openOwnerPart(
        _ grant: NativeShareGrant, id: UUID, kit: NativeSyncRecoveryKit
    ) -> (participantID: String, secret: NativeSyncRecoveryKit, expiresAt: Date)? {
        guard let key = try? NativeSyncKey(bytes: kit.code),
            let envelope = try? NativeSyncEnvelope(
                header: ownerHeader(spaceID: kit.spaceID, invitationID: id), sealed: grant.sealedOwner),
            let plain = try? services.crypto.open(envelope, key: key),
            let part = try? JSONDecoder().decode(OwnerPart.self, from: plain),
            let secret = try? NativeSyncRecoveryKit(spaceID: kit.spaceID, code: part.secret)
        else { return nil }
        return (part.participantID, secret, Date(timeIntervalSince1970: part.expiresAt))
    }

    private func openTerms(
        _ grant: NativeShareGrant, secret: NativeSyncRecoveryKit, spaceID: SpaceID, invitationID: UUID
    ) throws -> (role: NativeSpaceRole, expiresAt: Date) {
        do {
            let envelope = try NativeSyncEnvelope(
                header: termsHeader(spaceID: spaceID, invitationID: invitationID), sealed: grant.sealedTerms)
            let plain = try services.crypto.open(envelope, key: try .init(bytes: secret.code))
            let terms = try JSONDecoder().decode(Terms.self, from: plain)
            return (terms.role, Date(timeIntervalSince1970: terms.expiresAt))
        } catch { throw NativeSharingError.mismatch }
    }

    private func open(_ record: NativeSyncKeyRecord, with secret: NativeSyncRecoveryKit) throws -> NativeSyncKey {
        do { return try services.crypto.open(record, with: secret) } catch { throw NativeSharingError.mismatch }
    }

    // MARK: Rules

    /// A person who left has no place on the share but kept the key, so the book key rotates. Expired invitations end.
    private func reconcileGrants(spaceID: SpaceID, at instant: Date) async throws {
        guard let kit = try await services.keys.kit(spaceID: spaceID),
            let directory = try await services.authority.directory(spaceID: spaceID, zoneOwner: nil)
        else { return }
        let people = try await services.authority.participants(spaceID: spaceID)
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
        guard !expired.isEmpty else { return }
        for item in expired { try await services.authority.removeParticipant(item.participantID, spaceID: spaceID) }
        try await updateDirectory(spaceID) { directory in
            for item in expired { directory.grants[item.id] = nil }
        }
    }

    /// The Core rule for an invitation: the inviter holds the right now, and offers no more than the inviter holds.
    private func validateTerms(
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

    private func requireOwner(_ spaceID: SpaceID, instant: Date, permission: SpacePermission) throws {
        guard let record = try readAccess(spaceID) else { return }
        guard record.allows(permission, at: instant) else { throw NativeSharingError.notAllowed }
    }

    private func ownerKit(_ spaceID: SpaceID) async throws -> NativeSyncRecoveryKit {
        guard try await services.state.read(spaceID: spaceID) != nil,
            let kit = try await services.keys.kit(spaceID: spaceID)
        else { throw NativeSharingError.syncRequired }
        return kit
    }

    private func readAccess(_ spaceID: SpaceID) throws -> NativeSpaceAccessRecord? {
        do { return try services.access.read(spaceID: spaceID) } catch { throw NativeSpaceAccessError.accessUnknown }
    }

    private func mapped<Value>(_ work: () async throws -> Value) async throws -> Value {
        do { return try await work() } catch { throw map(error) }
    }

    private func map(_ error: any Error) -> any Error {
        if error is NativeSharingError || error is NativeSpaceAccessError || error is CancellationError { return error }
        if let error = error as? NativeSyncError, error == .accountUnavailable {
            return NativeSharingError.accountUnavailable
        }
        return NativeSharingError.transport
    }
}
