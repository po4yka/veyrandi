import Foundation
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

    func rotate(
        spaceID: SpaceID, removing removed: Set<UUID>, ending ended: Set<UUID> = [], at instant: Date
    ) async throws {
        let generation = try services.access.read(spaceID: spaceID)?.generation
        let kit = try await ownerKit(spaceID)
        let known = try await services.keys.epochKeys(spaceID: spaceID)
        var rotated: (key: NativeSyncKey, epoch: Int)?
        try await updateDirectory(spaceID) { directory in
            for id in removed { directory.grants[id] = nil }
            for id in ended {
                guard let grant = directory.grants[id], openOwnerPart(grant, id: id, kit: kit)?.deviceKey == nil
                else { continue }
                directory.grants[id] = nil
            }
            try restoreEpochs(known, in: &directory, kit: kit)
            let latest = (Array(directory.epochs.keys) + [1]).max() ?? 1
            guard latest < Int.max else { throw NativeSyncError.damaged }
            let epoch = latest + 1
            let key = try services.crypto.newKey()
            directory.epochs[epoch] = try services.crypto.seal(key, epoch: epoch, with: kit)
            try await resealGrants(in: &directory, kit: kit, at: instant)
            rotated = (key, epoch)
        }
        if let rotated { try await services.keys.saveEpochKey(rotated.key, epoch: rotated.epoch, spaceID: spaceID) }
        if var record = try services.access.read(spaceID: spaceID), record.generation == generation {
            record.rotationPending = false
            try services.access.save(record)
        }
    }

    func repair(kit: NativeSyncRecoveryKit, at instant: Date) async throws {
        let known = try await services.keys.epochKeys(spaceID: kit.spaceID)
        try await updateDirectory(kit.spaceID) { directory in
            try restoreEpochs(known, in: &directory, kit: kit)
            try await resealGrants(in: &directory, kit: kit, at: instant)
        }
    }

    private func restoreEpochs(
        _ known: [Int: NativeSyncKey], in directory: inout NativeShareDirectory, kit: NativeSyncRecoveryKit
    ) throws {
        directory.epochs = directory.epochs.filter { epoch, sealed in
            openedKey(sealed, epoch: epoch, with: kit) != nil
        }
        for (epoch, key) in known where directory.epochs[epoch] == nil {
            directory.epochs[epoch] = try services.crypto.seal(key, epoch: epoch, with: kit)
        }
    }

    private func resealGrants(
        in directory: inout NativeShareDirectory, kit: NativeSyncRecoveryKit, at instant: Date
    ) async throws {
        let keys = try await bookKeys(in: directory, kit: kit)
        for (id, grant) in directory.grants {
            directory.grants[id] = try resealed(grant, id: id, keys: keys, kit: kit, at: instant)
        }
    }

    private func resealed(
        _ grant: NativeShareGrant, id: UUID, keys: [Int: NativeSyncKey], kit: NativeSyncRecoveryKit, at instant: Date
    ) throws -> NativeShareGrant? {
        guard let owner = openOwnerPart(grant, id: id, kit: kit) else { return nil }
        switch owner.recipient {
        case .device(let publicKey):
            return try deviceGrant(owner, publicKey: publicKey, keys: keys, invitationID: id, kit: kit)
        case .link(let code):
            guard instant < owner.expiry, case .link(let terms, _) = grant.access else { return grant }
            let secret = try NativeSyncRecoveryKit(spaceID: kit.spaceID, code: code)
            let sealed = try linkKeys(keys, secret: secret, invitationID: id, kit: kit)
            return .init(sealedOwner: grant.sealedOwner, access: .link(terms: terms, keys: sealed))
        }
    }

    func bookKeys(in directory: NativeShareDirectory, kit: NativeSyncRecoveryKit) async throws -> [Int: NativeSyncKey] {
        guard let base = try await services.keys.key(spaceID: kit.spaceID) else {
            throw NativeSharingError.syncRequired
        }
        var keys = try await services.keys.epochKeys(spaceID: kit.spaceID)
        keys.merge(opened(directory.epochs, with: kit)) { $1 }
        keys[1] = base
        return keys
    }

    func deviceGrant(
        _ owner: NativeShareOwnerPart, publicKey: Data, keys: [Int: NativeSyncKey], invitationID: UUID,
        kit: NativeSyncRecoveryKit
    ) throws -> NativeShareGrant {
        let confirmed = NativeShareOwnerPart(
            participantID: owner.participantID, addsPerson: owner.addsPerson, expiresAt: owner.expiresAt,
            recipient: .device(publicKey))
        return .init(
            sealedOwner: try sealed(confirmed, invitationID: invitationID, kit: kit),
            access: .device(
                try services.crypto.sealKeys(keys, to: publicKey, invitationID: invitationID, signedBy: kit)))
    }

    func linkKeys(
        _ keys: [Int: NativeSyncKey], secret: NativeSyncRecoveryKit, invitationID: UUID, kit: NativeSyncRecoveryKit
    ) throws -> NativeSyncGrant {
        try services.crypto.sealKeys(
            keys, to: try services.crypto.invitationKey(of: secret).publicKey, invitationID: invitationID,
            signedBy: kit)
    }

    @discardableResult
    func refreshOwnerKeys(spaceID: SpaceID) async throws -> Bool {
        guard let kit = try await services.keys.kit(spaceID: spaceID),
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)
        else { return false }
        return try await saveEpochs(opened(directory.epochs, with: kit), in: directory, spaceID: spaceID)
    }

    func refreshMemberKeys(_ record: NativeSpaceAccessRecord, sharedZone: NativeSharedZone) async throws -> Bool {
        let spaceID = record.spaceID
        guard let invitation = record.invitationID, var vault = try await services.keys.vault(spaceID: spaceID),
            let member = try vault.memberKey(), let ownerKey = vault.shareOwnerKey,
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: sharedZone),
            vault.shareInvitation == invitation
        else { throw NativeSyncError.missingKey }
        let recipient: NativeSyncMemberKey
        let sealed: NativeSyncGrant
        switch directory.grants[invitation]?.access {
        case nil: throw NativeSyncError.missingKey
        case .link(_, let grant):
            guard let secret = try vault.kit() else { throw NativeSyncError.missingKey }
            try await publish(member, for: invitation, secret: secret, sharedZone: sharedZone)
            (recipient, sealed) = (try services.crypto.invitationKey(of: secret), grant)
        case .device(let grant): (recipient, sealed) = (member, grant)
        }
        let keys: [Int: NativeSyncKey]
        do {
            keys = try services.crypto.openKeys(
                sealed, with: recipient, invitationID: invitation, ownerKey: ownerKey, spaceID: spaceID)
        } catch {
            NativeFailureLog.record("Member key grant opening", error)
            throw NativeSyncError.missingKey
        }
        if vault.takeShared(keys, confirmed: recipient == member) { try await services.keys.write(vault) }
        let current = directory.epochs.keys.max() ?? 1
        return try keys.keys.max() == current && vault.epochKeys().keys.max() ?? 1 == current
    }

    private func saveEpochs(
        _ opened: [Int: NativeSyncKey], in directory: NativeShareDirectory, spaceID: SpaceID
    ) async throws -> Bool {
        guard var vault = try await services.keys.vault(spaceID: spaceID) else { return false }
        var known = try vault.epochKeys()
        let new = opened.filter { epoch, key in epoch > 1 && known[epoch] != key }
        for (epoch, key) in new {
            try vault.setEpochKey(key, epoch: epoch)
            known[epoch] = key
        }
        if !new.isEmpty { try await services.keys.write(vault) }
        return known.keys.max() ?? 1 == directory.epochs.keys.max() ?? 1
    }

    func opened(
        _ records: [Int: NativeSyncKeyRecord], with kit: NativeSyncRecoveryKit
    ) -> [Int: NativeSyncKey] {
        records.reduce(into: [:]) { keys, item in
            keys[item.key] = openedKey(item.value, epoch: item.key, with: kit)
        }
    }

    private func openedKey(
        _ record: NativeSyncKeyRecord, epoch: Int, with kit: NativeSyncRecoveryKit
    ) -> NativeSyncKey? {
        do {
            return try services.crypto.open(record, epoch: epoch, with: kit)
        } catch {
            NativeFailureLog.record("Epoch key opening", error)
            return nil
        }
    }
}
