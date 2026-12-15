public import Foundation
import VeyrandiCore

extension NativeSharingService {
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
        let generation = try services.access.read(spaceID: spaceID)?.generation
        let kit = try await ownerKit(spaceID)
        let known = try await services.keys.epochKeys(spaceID: spaceID)
        var rotated: (key: NativeSyncKey, epoch: Int)?
        try await updateDirectory(spaceID) { directory in
            for id in removed { directory.grants[id] = nil }
            directory.epochs = directory.epochs.filter { epoch, sealed in
                openedKey(sealed, epoch: epoch, with: kit) != nil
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
        if var record = try services.access.read(spaceID: spaceID), record.generation == generation {
            record.rotationPending = false
            try services.access.save(record)
        }
    }

    @discardableResult
    func refreshOwnerKeys(spaceID: SpaceID) async throws -> Bool {
        guard let kit = try await services.keys.kit(spaceID: spaceID),
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)
        else { return false }
        return try await refreshEpochs(directory.epochs, in: directory, with: kit)
    }

    @discardableResult
    func refreshMemberKeys(_ record: NativeSpaceAccessRecord, sharedZone: NativeSharedZone) async throws -> Bool {
        guard let invitation = record.invitationID, let secret = try await services.keys.kit(spaceID: record.spaceID),
            let directory = try await services.authority.directory(spaceID: record.spaceID, sharedZone: sharedZone),
            let grant = directory.grants[invitation], grant.keys[1] != nil
        else { return false }
        return try await refreshEpochs(grant.keys, in: directory, with: secret)
    }

    private func refreshEpochs(
        _ records: [Int: NativeSyncKeyRecord], in directory: NativeShareDirectory, with kit: NativeSyncRecoveryKit
    ) async throws -> Bool {
        let current = directory.epochs.keys.max() ?? 1
        var known = try await services.keys.epochKeys(spaceID: kit.spaceID)
        for (epoch, sealed) in records where epoch > 1 && directory.epochs[epoch] != nil && known[epoch] == nil {
            guard let key = openedKey(sealed, epoch: epoch, with: kit) else { continue }
            try await services.keys.saveEpochKey(key, epoch: epoch, spaceID: kit.spaceID)
            known[epoch] = key
        }
        return (known.keys.max() ?? 1) == current && (records.keys.max() ?? 1) == current
    }

    // swiftlint:disable:next function_parameter_count
    func sealedGrant(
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
            terms, header: termsHeader(spaceID: spaceID, invitationID: id),
            key: try services.crypto.termsKey(of: secret))
        let owner = OwnerPart(
            participantID: participantID, secret: secret.code, expiresAt: expiresAt.timeIntervalSince1970)
        let sealedOwner = try services.crypto.seal(
            try JSONEncoder().encode(owner), header: ownerHeader(spaceID: spaceID, invitationID: id),
            key: try services.crypto.ownerPartKey(of: kit))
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
        do {
            let key = try services.crypto.ownerPartKey(of: kit)
            let envelope = try NativeSyncEnvelope(
                header: ownerHeader(spaceID: kit.spaceID, invitationID: id), sealed: grant.sealedOwner)
            let plain = try services.crypto.open(envelope, key: key)
            let part = try JSONDecoder().decode(OwnerPart.self, from: plain)
            let secret = try NativeSyncRecoveryKit(spaceID: kit.spaceID, code: part.secret)
            return (part.participantID, secret, Date(timeIntervalSince1970: part.expiresAt))
        } catch {
            NativeFailureLog.record("Invitation owner part opening", error)
            return nil
        }
    }

    func openedKey(_ record: NativeSyncKeyRecord, epoch: Int, with kit: NativeSyncRecoveryKit) -> NativeSyncKey? {
        do {
            return try services.crypto.open(record, epoch: epoch, with: kit)
        } catch {
            NativeFailureLog.record("Epoch key opening", error)
            return nil
        }
    }
}
