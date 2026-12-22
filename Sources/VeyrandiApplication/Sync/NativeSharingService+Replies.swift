import Foundation
import VeyrandiCore

extension NativeSharingService {
    @discardableResult
    func reconcileGrants(spaceID: SpaceID, at instant: Date) async throws -> Bool {
        let known = try await services.keys.epochKeys(spaceID: spaceID)
        guard let kit = try await services.keys.kit(spaceID: spaceID),
            let directory = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)
        else { return false }
        let replies = try await services.authority.replies(spaceID: spaceID)
        let people =
            directory.grants.isEmpty
            ? [] : try await services.authority.participants(spaceID: spaceID, sharedZone: nil)
        let review = reviewed(directory.grants, replies: replies, people: people, kit: kit, at: instant)
        for person in review.lapsed { try await services.authority.removeParticipant(person, spaceID: spaceID) }
        if !review.confirmed.isEmpty || !review.unused.isEmpty {
            try await updateDirectory(spaceID) { try await settle(review, in: &$0, kit: kit) }
        }
        let epochs = opened(directory.epochs, with: kit)
        let damaged = epochs.count < directory.epochs.count || known.keys.contains { directory.epochs[$0] == nil }
        if !review.departed.isEmpty || !review.ended.isEmpty || (damaged && (review.provesKit || !epochs.isEmpty)) {
            try await rotate(spaceID: spaceID, removing: review.departed, ending: review.ended, at: instant)
        }
        await closeSettledReplies(replies, spaceID: spaceID)
        return true
    }

    private struct Review {
        var provesKit = false
        var departed: Set<UUID> = []
        var ended: Set<UUID> = []
        var unused: Set<UUID> = []
        var confirmed: [UUID: Data] = [:]
        var lapsed: Set<String> = []
    }

    private func reviewed(
        _ grants: [UUID: NativeShareGrant], replies: [NativeShareReply], people: [NativeShareParticipant],
        kit: NativeSyncRecoveryKit, at instant: Date
    ) -> Review {
        var review = Review()
        for (id, grant) in grants {
            guard let owner = openOwnerPart(grant, id: id, kit: kit) else { continue }
            review.provesKit = true
            guard let person = people.first(where: { $0.id == owner.participantID }) else {
                review.departed.insert(id)
                continue
            }
            guard case .link(let code) = owner.recipient else { continue }
            let reply = person.accepted ? replies.first { $0.invitationID == id && $0.sealedKey != nil } : nil
            if let sealed = reply?.sealedKey, reply?.savedAt ?? instant < owner.expiry,
                let key = usableMemberKey(sealed, invitationID: id, code: code, kit: kit)
            {
                review.confirmed[id] = key
            } else if person.accepted, reply != nil || instant >= owner.expiry {
                review.ended.insert(id)
            } else if instant >= owner.expiry {
                review.unused.insert(id)
                review.lapsed.insert(person.id)
            }
        }
        return review
    }

    private func settle(
        _ review: Review, in directory: inout NativeShareDirectory, kit: NativeSyncRecoveryKit
    ) async throws {
        let keys = try await bookKeys(in: directory, kit: kit)
        for (id, grant) in directory.grants {
            guard let owner = openOwnerPart(grant, id: id, kit: kit), owner.deviceKey == nil else { continue }
            if let publicKey = review.confirmed[id] {
                directory.grants[id] = try deviceGrant(
                    owner, publicKey: publicKey, keys: keys, invitationID: id, kit: kit)
            } else if review.unused.contains(id) {
                directory.grants[id] = nil
            }
        }
    }

    private func closeSettledReplies(_ replies: [NativeShareReply], spaceID: SpaceID) async {
        guard !replies.isEmpty else { return }
        do {
            let grants = try await services.authority.directory(spaceID: spaceID, sharedZone: nil)?.grants ?? [:]
            let settled = replies.map(\.invitationID).filter { id in
                if case .link = grants[id]?.access { false } else { true }
            }
            guard !settled.isEmpty else { return }
            try await services.authority.closeReplies(Set(settled), spaceID: spaceID)
        } catch {
            NativeFailureLog.record("Invitation reply cleanup", error)
        }
    }

    func publish(
        _ member: NativeSyncMemberKey, for invitationID: UUID, secret: NativeSyncRecoveryKit,
        sharedZone: NativeSharedZone
    ) async throws {
        let spaceID = secret.spaceID
        let stored: Data?
        do {
            stored = try await services.authority.reply(
                invitationID: invitationID, spaceID: spaceID, sharedZone: sharedZone)
            if stored == nil {
                let proof = try services.crypto.seal(
                    member.publicKey, header: replyHeader(spaceID: spaceID, invitationID: invitationID),
                    key: try services.crypto.memberProofKey(of: secret))
                try await services.authority.sendReply(
                    proof.sealed, invitationID: invitationID, spaceID: spaceID, sharedZone: sharedZone)
            }
        } catch let error where !(error is CancellationError) {
            NativeFailureLog.record("Member key reply", error)
            return
        }
        guard let stored else { return }
        guard
            openedMemberKey(stored, invitationID: invitationID, spaceID: spaceID, code: secret.code)
                == member.publicKey
        else { throw NativeSyncError.missingKey }
    }

    private func usableMemberKey(
        _ sealed: Data, invitationID: UUID, code: Data, kit: NativeSyncRecoveryKit
    ) -> Data? {
        guard let key = openedMemberKey(sealed, invitationID: invitationID, spaceID: kit.spaceID, code: code) else {
            return nil
        }
        do {
            _ = try services.crypto.sealKeys([:], to: key, invitationID: invitationID, signedBy: kit)
            return key
        } catch {
            NativeFailureLog.record("Member key check", error)
            return nil
        }
    }

    private func openedMemberKey(_ sealed: Data, invitationID: UUID, spaceID: SpaceID, code: Data) -> Data? {
        do {
            let secret = try NativeSyncRecoveryKit(spaceID: spaceID, code: code)
            let envelope = try NativeSyncEnvelope(
                header: replyHeader(spaceID: spaceID, invitationID: invitationID), sealed: sealed)
            return try services.crypto.open(envelope, key: try services.crypto.memberProofKey(of: secret))
        } catch {
            NativeFailureLog.record("Member key proof opening", error)
            return nil
        }
    }

    private func replyHeader(spaceID: SpaceID, invitationID: UUID) -> NativeSyncHeader {
        .init(spaceID: spaceID, objectID: invitationID, format: Self.replyFormat)
    }
}
