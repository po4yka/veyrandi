public import Foundation
public import VeyrandiCore

public enum NativeSharingError: Error, Equatable, Sendable {
    /// Sharing uses the encrypted iCloud copy, so sync must be on and this device must hold the recovery kit.
    case syncRequired
    case notAllowed
    /// iCloud found no account for this email address or phone number.
    case contactNotFound
    case alreadyOnShare
    /// Another device changed the directory first. The service reads again.
    case directoryChanged
    case invalidContact
    case invalidLink
    case expired
    /// The owner revoked this invitation or removed this person.
    case revoked
    case alreadyJoined
    /// The invitation does not match what iCloud grants, so nothing was joined.
    case mismatch
    case accountUnavailable
    case transport
}

/// The email address or phone number of the person to invite. It goes only to iCloud, and only when an invitation
/// is created. The description hides it, so it cannot reach a log.
public struct NativeSharingContact: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case email, phone }
    public let kind: Kind
    public let value: String

    public init(_ text: String) throws {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = value.filter(\.isNumber)
        if value.contains("@"), !value.hasPrefix("@"), !value.hasSuffix("@"), !value.contains(where: \.isWhitespace) {
            kind = .email
        } else if digits.count >= 7, value.allSatisfy({ $0.isNumber || "+-() ".contains($0) }) {
            kind = .phone
        } else {
            throw NativeSharingError.invalidContact
        }
        self.value = value
    }
}

extension NativeSharingContact: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted contact>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["contact": "<redacted>"]) }
}

/// One person on the share as iCloud reports them.
public struct NativeShareParticipant: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String?
    public let role: NativeSpaceRole
    public let accepted: Bool
    public let isCurrentUser: Bool

    public init(id: String, name: String?, role: NativeSpaceRole, accepted: Bool, isCurrentUser: Bool = false) {
        self.id = id
        self.name = name
        self.role = role
        self.accepted = accepted
        self.isCurrentUser = isCurrentUser
    }
}

/// What iCloud says about an invitation before the person accepts it.
public struct NativeSharePreview: Hashable, Sendable {
    public let role: NativeSpaceRole
    public let accepted: Bool
    public let ownerName: String?
    public init(role: NativeSpaceRole, accepted: Bool, ownerName: String?) {
        self.role = role
        self.accepted = accepted
        self.ownerName = ownerName
    }
}

/// The book keys of one invited person, sealed under the secret in their invitation link.
public struct NativeShareGrant: Hashable, Sendable, Codable {
    /// The person, the link secret and the expiry. Only the recovery kit opens it, so a rotation can reach this person.
    public let sealedOwner: Data
    /// The role and expiry, authenticated under the secret of the link.
    public let sealedTerms: Data
    public var keys: [Int: NativeSyncKeyRecord]

    public init(sealedOwner: Data, sealedTerms: Data, keys: [Int: NativeSyncKeyRecord]) {
        self.sealedOwner = sealedOwner
        self.sealedTerms = sealedTerms
        self.keys = keys
    }
}

/// One record in the zone of the book. Only the recovery kit opens `epochs` and each `sealedOwner`; only one link
/// secret opens each grant. An editor can overwrite this record but cannot forge it: authentication fails and no key
/// changes.
public struct NativeShareDirectory: Hashable, Sendable, Codable {
    /// Book keys of epoch 2 and later. The key record of the book holds epoch 1.
    public var epochs: [Int: NativeSyncKeyRecord]
    public var grants: [UUID: NativeShareGrant]
    /// The cloud version that this copy was read from. Saving over another version fails.
    public var serverVersion: Data?

    private enum CodingKeys: String, CodingKey { case epochs, grants }

    public init(
        epochs: [Int: NativeSyncKeyRecord] = [:], grants: [UUID: NativeShareGrant] = [:], serverVersion: Data? = nil
    ) {
        self.epochs = epochs
        self.grants = grants
        self.serverVersion = serverVersion
    }
}

/// The share authority. CloudKit enforces each result of this boundary for every client; a local check cannot.
public protocol NativeSharingAuthority: Sendable {
    /// Every person on the share of the book, without the owner. Empty when the book has no share.
    func participants(spaceID: SpaceID) async throws -> [NativeShareParticipant]
    /// Adds this person to the share and returns their participant identity and the share address. Throws
    /// `alreadyOnShare` for a person who is on it, whose current access an invitation must not change.
    func addParticipant(
        _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
    ) async throws -> (participantID: String, shareURL: URL)
    func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) async throws
    func removeParticipant(_ participantID: String, spaceID: SpaceID) async throws
    /// `zoneOwner` is nil for the owner, whose zone is in the private database.
    func directory(spaceID: SpaceID, zoneOwner: String?) async throws -> NativeShareDirectory?
    /// Throws `directoryChanged` when the cloud holds another version than `serverVersion`.
    func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) async throws

    func preview(shareURL: URL) async throws -> NativeSharePreview
    /// Accepts the share and returns the account of the zone.
    func accept(shareURL: URL) async throws -> String
    /// The current role of this person, or nil when iCloud no longer gives this person the book.
    func currentRole(spaceID: SpaceID, zoneOwner: String) async throws -> NativeSpaceRole?
    func leave(spaceID: SpaceID, zoneOwner: String) async throws
}

/// The invitation as one link. The fragment holds the secret, so the system never sends it in a request.
public struct NativeSharingInvitationLink: Hashable, Sendable {
    public static let scheme = "veyrandi"
    public static let host = "join"
    private static let maximumLength = 4096

    public let spaceID: SpaceID
    public let invitationID: UUID
    public let shareURL: URL
    public let secret: NativeSyncRecoveryKit
    public let bookName: String
    public let role: NativeSpaceRole
    public let expiresAt: Date

    private struct Wire: Codable {
        let space: UUID, invitation: UUID, share: URL, secret: Data, name: String, role: NativeSpaceRole, expires: Date
    }

    public init(
        invitationID: UUID, shareURL: URL, secret: NativeSyncRecoveryKit, bookName: String, role: NativeSpaceRole,
        expiresAt: Date
    ) {
        spaceID = secret.spaceID
        self.invitationID = invitationID
        self.shareURL = shareURL
        self.secret = secret
        self.bookName = bookName
        self.role = role
        self.expiresAt = expiresAt
    }

    /// Reads a link from an untrusted source. Only a CloudKit share over HTTPS can pass.
    public init(text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= Self.maximumLength, let components = URLComponents(string: trimmed),
            components.scheme == Self.scheme, components.host == Self.host, components.path.isEmpty,
            components.query == nil, let fragment = components.fragment,
            let data = Self.decode(fragment), let wire = try? Self.coder.decoder.decode(Wire.self, from: data),
            wire.share.scheme == "https", wire.role != .owner, !wire.name.isEmpty,
            let secret = try? NativeSyncRecoveryKit(spaceID: SpaceID(wire.space), code: wire.secret)
        else { throw NativeSharingError.invalidLink }
        self.init(
            invitationID: wire.invitation, shareURL: wire.share, secret: secret, bookName: wire.name,
            role: wire.role, expiresAt: wire.expires)
    }

    /// Read only to share or copy the link after an explicit request.
    public var text: String {
        let wire = Wire(
            space: spaceID.rawValue, invitation: invitationID, share: shareURL, secret: secret.code, name: bookName,
            role: role, expires: expiresAt)
        let data = (try? Self.coder.encoder.encode(wire)) ?? Data()
        return "\(Self.scheme)://\(Self.host)#\(Self.encode(data))"
    }

    public static func isInvitation(_ url: URL) -> Bool { url.scheme == scheme && url.host == host }

    private static let coder: (encoder: JSONEncoder, decoder: JSONDecoder) = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = .sortedKeys
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return (encoder, decoder)
    }()

    private static func encode(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func decode(_ text: String) -> Data? {
        var value = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        value += String(repeating: "=", count: (4 - value.count % 4) % 4)
        return Data(base64Encoded: value)
    }
}

extension NativeSharingInvitationLink: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "<redacted invitation link>" }
    public var debugDescription: String { description }
    public var customMirror: Mirror { Mirror(self, children: ["link": "<redacted>"]) }
}

/// Everything that the Members page shows, read from iCloud and the access record of this device.
public struct NativeSharingOverview: Hashable, Sendable {
    public struct Invitation: Hashable, Sendable, Identifiable {
        public let id: UUID
        public let participantID: String
        public let name: String?
        public let role: NativeSpaceRole
        public let expiresAt: Date
    }
    public let role: NativeSpaceRole
    public let members: [NativeShareParticipant]
    public let invitations: [Invitation]

    public static let privateBook = Self(role: .owner, members: [], invitations: [])
    public init(role: NativeSpaceRole, members: [NativeShareParticipant], invitations: [Invitation]) {
        self.role = role
        self.members = members
        self.invitations = invitations
    }
}

/// The sharing side of one sync. The engine asks before it talks to iCloud.
public protocol NativeSyncAccessPreparing: Sendable {
    /// Rechecks access and refreshes book keys. Returns false when this person cannot upload now; their commands
    /// stay on this device as waiting work. Throws `accessEnded` when iCloud no longer gives this person the book.
    func prepareSync(spaceID: SpaceID, at instant: Date) async throws -> Bool
    /// Fetches keys of a newer epoch after a sync found a record that this device cannot open yet.
    func refreshKeys(spaceID: SpaceID) async throws
    /// True when this person joined the book through a share link. Their kit is the link secret, which does not
    /// open the key record of the book.
    func isMember(spaceID: SpaceID) async throws -> Bool
}
