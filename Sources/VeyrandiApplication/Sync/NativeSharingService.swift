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
    private static let termsFormat = "veyrandi-share-terms-1"
    private static let ownerFormat = "veyrandi-share-owner-1"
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
        try await mapped { try await refreshOwnerKeys(spaceID: spaceID) }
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
                    guard let key = try? services.crypto.open(sealed, epoch: epoch, with: kit) else { continue }
                    complete.keys[epoch] = try services.crypto.seal(key, epoch: epoch, with: secret)
                }
                directory.grants[invitationID] = complete
            }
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

    public func join(  // swiftlint:disable:this cyclomatic_complexity
        _ link: NativeSharingInvitationLink, at instant: Date
    ) async throws {
        let previous = try readAccess(link.spaceID)
        let hasKey = try await services.keys.key(spaceID: link.spaceID) != nil
        if let previous {
            guard previous.standing != .active || !hasKey else { throw NativeSharingError.alreadyJoined }
        } else if hasKey {
            throw NativeSharingError.alreadyJoined
        }
        let preview = try await preview(link, at: instant)
        let sharedZone = try await mapped { try await services.authority.accept(shareURL: link.shareURL) }
        do {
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
                try await services.keys.save(key, kit: link.secret)
                for (epoch, record) in grant.keys where epoch > 1 {
                    try await services.keys.saveEpochKey(
                        try open(record, epoch: epoch, with: link.secret), epoch: epoch, spaceID: link.spaceID)
                }
                if try await services.state.read(spaceID: link.spaceID) == nil {
                    try await services.state.save(.init(), spaceID: link.spaceID)
                }
            } catch {
                if !hasKey { try? await services.keys.remove(spaceID: link.spaceID) }
                if let previous {
                    try? services.access.save(previous)
                } else {
                    try? services.access.remove(spaceID: link.spaceID)
                }
                throw error
            }
        } catch {
            if !preview.accepted { try? await services.authority.leave(spaceID: link.spaceID, sharedZone: sharedZone) }
            throw map(error)
        }
    }

}

extension NativeSharingService {
    public func leave(spaceID: SpaceID, at instant: Date) async throws {
        guard var record = try readAccess(spaceID), let sharedZone = record.sharedZone, record.standing == .active
        else {
            throw NativeSharingError.notAllowed
        }
        try await mapped { try await services.authority.leave(spaceID: spaceID, sharedZone: sharedZone) }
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
        guard var record = try services.access.read(spaceID: spaceID) else {
            try await refreshOwnerKeys(spaceID: spaceID)
            return true
        }
        guard record.standing != .left else { throw NativeSyncError.accessEnded }
        guard let sharedZone = record.sharedZone else {
            try await reconcileGrants(spaceID: spaceID, at: instant)
            if try services.access.read(spaceID: spaceID)?.rotationPending == true {
                try await rotate(spaceID: spaceID, removing: [])
            }
            try await refreshOwnerKeys(spaceID: spaceID)
            return true
        }
        return try await prepareMember(&record, sharedZone: sharedZone, at: instant)
    }

    private func prepareMember(
        _ record: inout NativeSpaceAccessRecord, sharedZone: NativeSharedZone, at instant: Date
    ) async throws -> Bool {
        guard let role = try await services.authority.currentRole(spaceID: record.spaceID, sharedZone: sharedZone)
        else {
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
        try await refreshMemberKeys(record, sharedZone: sharedZone)
        return record.canWrite
    }

    public func isMember(spaceID: SpaceID) throws -> Bool { try readAccess(spaceID)?.isMember ?? false }

    public func refreshKeys(spaceID: SpaceID) async throws {
        if let record = try services.access.read(spaceID: spaceID), let sharedZone = record.sharedZone {
            try await refreshMemberKeys(record, sharedZone: sharedZone)
        } else {
            try await refreshOwnerKeys(spaceID: spaceID)
        }
    }

    func updateDirectory(
        _ spaceID: SpaceID, _ change: (inout NativeShareDirectory) async throws -> Void
    ) async throws {
        for attempt in 0..<4 {
            var directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil) ?? .init()
            try await change(&directory)
            do {
                try await services.authority.saveDirectory(directory, spaceID: spaceID)
                return
            } catch NativeSharingError.directoryChanged where attempt < 3 {
                continue
            }
        }
    }

    func rotate(spaceID: SpaceID, removing removed: Set<UUID>) async throws {
        let kit = try await ownerKit(spaceID)
        let known = try await services.keys.epochKeys(spaceID: spaceID)
        var rotated: (key: NativeSyncKey, epoch: Int)?
        try await updateDirectory(spaceID) { directory in
            for id in removed { directory.grants[id] = nil }
            directory.epochs = directory.epochs.filter { epoch, sealed in
                (try? services.crypto.open(sealed, epoch: epoch, with: kit)) != nil
            }
            for (epoch, key) in known where directory.epochs[epoch] == nil {
                directory.epochs[epoch] = try services.crypto.seal(key, epoch: epoch, with: kit)
            }
            let latest = (Array(directory.epochs.keys) + [1]).max() ?? 1
            guard latest < Int.max else { throw NativeSyncError.damaged }
            let epoch = latest + 1
            let key = try services.crypto.newKey()
            directory.epochs[epoch] = try services.crypto.seal(key, epoch: epoch, with: kit)
            for (id, grant) in directory.grants {
                guard let opened = openOwnerPart(grant, id: id, kit: kit) else {
                    directory.grants[id] = nil
                    continue
                }
                directory.grants[id]?.keys[epoch] = try services.crypto.seal(key, epoch: epoch, with: opened.secret)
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
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)
        else { return }
        let known = try await services.keys.epochKeys(spaceID: spaceID)
        for (epoch, record) in directory.epochs where known[epoch] == nil {
            guard let key = try? services.crypto.open(record, epoch: epoch, with: kit) else { continue }
            try await services.keys.saveEpochKey(key, epoch: epoch, spaceID: spaceID)
        }
    }

    private func refreshMemberKeys(_ record: NativeSpaceAccessRecord, sharedZone: NativeSharedZone) async throws {
        guard let invitation = record.invitationID, let secret = try await services.keys.kit(spaceID: record.spaceID),
            let directory = try await services.authority.directory(spaceID: record.spaceID, sharedZone: sharedZone),
            let grant = directory.grants[invitation]
        else { return }
        let known = try await services.keys.epochKeys(spaceID: record.spaceID)
        for (epoch, sealed) in grant.keys where epoch > 1 && known[epoch] == nil {
            guard let key = try? services.crypto.open(sealed, epoch: epoch, with: secret) else { continue }
            try await services.keys.saveEpochKey(key, epoch: epoch, spaceID: record.spaceID)
        }
    }

    // swiftlint:disable:next function_parameter_count
    private func sealedGrant(
        id: UUID, participantID: String, secret: NativeSyncRecoveryKit, kit: NativeSyncRecoveryKit,
        role: NativeSpaceRole, expiresAt: Date, spaceID: SpaceID
    ) async throws -> NativeShareGrant {
        guard let base = try await services.keys.key(spaceID: spaceID) else { throw NativeSharingError.syncRequired }
        var keys = [1: try services.crypto.seal(base, epoch: 1, with: secret)]
        for (epoch, key) in try await services.keys.epochKeys(spaceID: spaceID) {
            keys[epoch] = try services.crypto.seal(key, epoch: epoch, with: secret)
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

    struct Terms: Codable {
        let role: NativeSpaceRole
        let expiresAt: TimeInterval
    }

    struct OwnerPart: Codable {
        let participantID: String
        let secret: Data
        let expiresAt: TimeInterval
    }

    func termsHeader(spaceID: SpaceID, invitationID: UUID) -> NativeSyncHeader {
        .init(spaceID: spaceID, objectID: invitationID, format: Self.termsFormat)
    }

    private func ownerHeader(spaceID: SpaceID, invitationID: UUID) -> NativeSyncHeader {
        .init(spaceID: spaceID, objectID: invitationID, format: Self.ownerFormat)
    }

    func openOwnerPart(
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

}
