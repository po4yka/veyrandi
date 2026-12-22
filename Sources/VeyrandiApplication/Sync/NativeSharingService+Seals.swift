import Foundation
import VeyrandiCore

struct NativeShareOwnerPart: Codable {
    enum Recipient: Codable {
        case link(Data)
        case device(Data)
    }

    let participantID: String
    let addsPerson: Bool
    let expiresAt: TimeInterval
    let recipient: Recipient

    var expiry: Date { Date(timeIntervalSince1970: expiresAt) }

    var deviceKey: Data? {
        guard case .device(let publicKey) = recipient else { return nil }
        return publicKey
    }
}

extension NativeSharingService {
    func sealedTerms(
        role: NativeSpaceRole, expiresAt: Date, invitationID: UUID, secret: NativeSyncRecoveryKit
    ) throws -> Data {
        try services.crypto.seal(
            try JSONEncoder().encode(Terms(role: role, expiresAt: expiresAt.timeIntervalSince1970)),
            header: termsHeader(spaceID: secret.spaceID, invitationID: invitationID),
            key: try services.crypto.termsKey(of: secret)
        ).sealed
    }

    func sealed(_ owner: NativeShareOwnerPart, invitationID: UUID, kit: NativeSyncRecoveryKit) throws -> Data {
        try services.crypto.seal(
            try JSONEncoder().encode(owner), header: ownerHeader(spaceID: kit.spaceID, invitationID: invitationID),
            key: try services.crypto.ownerPartKey(of: kit)
        ).sealed
    }

    struct Terms: Codable {
        let role: NativeSpaceRole
        let expiresAt: TimeInterval
    }

    func termsHeader(spaceID: SpaceID, invitationID: UUID) -> NativeSyncHeader {
        .init(spaceID: spaceID, objectID: invitationID, format: Self.termsFormat)
    }

    private func ownerHeader(spaceID: SpaceID, invitationID: UUID) -> NativeSyncHeader {
        .init(spaceID: spaceID, objectID: invitationID, format: Self.ownerFormat)
    }

    func openOwnerPart(_ grant: NativeShareGrant, id: UUID, kit: NativeSyncRecoveryKit) -> NativeShareOwnerPart? {
        do {
            let envelope = try NativeSyncEnvelope(
                header: ownerHeader(spaceID: kit.spaceID, invitationID: id), sealed: grant.sealedOwner)
            let plain = try services.crypto.open(envelope, key: try services.crypto.ownerPartKey(of: kit))
            return try JSONDecoder().decode(NativeShareOwnerPart.self, from: plain)
        } catch {
            NativeFailureLog.record("Invitation owner part opening", error)
            return nil
        }
    }
}
