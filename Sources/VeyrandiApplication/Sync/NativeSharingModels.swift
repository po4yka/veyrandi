public import Foundation
public import VeyrandiCore

public enum NativeSharingError: Error, Equatable, Sendable {
    case syncRequired
    case notAllowed
    case contactNotFound
    case alreadyOnShare
    case directoryChanged
    case invalidContact
    case invalidLink
    case expired
    case revoked
    case alreadyJoined
    case mismatch
    case accountUnavailable
    case transport
}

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

public struct NativeShareGrant: Hashable, Sendable, Codable {
    public enum Access: Hashable, Sendable, Codable {
        case link(terms: Data, keys: NativeSyncGrant)
        case device(NativeSyncGrant)
    }

    public let sealedOwner: Data
    public let access: Access

    public init(sealedOwner: Data, access: Access) {
        self.sealedOwner = sealedOwner
        self.access = access
    }
}

public struct NativeShareReply: Hashable, Sendable {
    public let invitationID: UUID
    public let sealedKey: Data?
    public let savedAt: Date?

    public init(invitationID: UUID, sealedKey: Data?, savedAt: Date?) {
        self.invitationID = invitationID
        self.sealedKey = sealedKey
        self.savedAt = savedAt
    }
}

public struct NativeShareDirectory: Hashable, Sendable, Codable {
    public var epochs: [Int: NativeSyncKeyRecord]
    public var grants: [UUID: NativeShareGrant]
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

public protocol NativeSharingAuthority: Sendable {
    func isCurrentCopy(salt: Data, spaceID: SpaceID) async throws -> Bool
    func participants(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> [NativeShareParticipant]
    func addParticipant(
        _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
    ) async throws -> String
    func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) async throws
    func removeParticipant(_ participantID: String, spaceID: SpaceID) async throws
    func directory(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> NativeShareDirectory?
    func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) async throws
    func openReply(
        invitationID: UUID, participantID: String, spaceID: SpaceID
    ) async throws -> (shareURL: URL, replyURL: URL)
    func replies(spaceID: SpaceID) async throws -> [NativeShareReply]
    func closeReplies(_ invitations: Set<UUID>, spaceID: SpaceID) async throws

    func preview(shareURL: URL) async throws -> NativeSharePreview
    func accept(shareURL: URL) async throws -> NativeSharedZone
    func currentRole(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws -> NativeSpaceRole?
    func leave(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws
    func acceptReply(replyURL: URL, invitationID: UUID, sharedZone: NativeSharedZone) async throws
    func reply(invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone) async throws -> Data?
    func sendReply(
        _ sealedKey: Data, invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone
    ) async throws
}

public struct NativeSharingInvitationLink: Hashable, Sendable {
    public static let prefix = "veyrandi-invitation-"
    private static let maximumLength = 4096

    public let spaceID: SpaceID
    public let invitationID: UUID
    public let shareURL: URL
    public let replyURL: URL
    public let secret: NativeSyncRecoveryKit
    public let ownerKey: Data
    public let bookName: String
    public let role: NativeSpaceRole
    public let expiresAt: Date

    private struct Wire: Codable {
        let space: UUID, invitation: UUID, share: URL, reply: URL, secret: Data, owner: Data, name: String
        let role: NativeSpaceRole, expires: Date
    }

    public init(
        invitationID: UUID, shareURL: URL, replyURL: URL, secret: NativeSyncRecoveryKit, ownerKey: Data,
        bookName: String, role: NativeSpaceRole, expiresAt: Date
    ) {
        spaceID = secret.spaceID
        self.invitationID = invitationID
        self.shareURL = shareURL
        self.replyURL = replyURL
        self.secret = secret
        self.ownerKey = ownerKey
        self.bookName = bookName
        self.role = role
        self.expiresAt = expiresAt
    }

    public init(text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= Self.maximumLength, trimmed.hasPrefix(Self.prefix),
            let data = Self.decode(String(trimmed.dropFirst(Self.prefix.count)))
        else { throw NativeSharingError.invalidLink }
        do {
            let wire = try Self.coder.decoder.decode(Wire.self, from: data)
            guard wire.share.scheme == "https", wire.reply.scheme == "https", wire.owner.count == 32,
                wire.role != .owner, !wire.name.isEmpty
            else { throw NativeSharingError.invalidLink }
            let secret = try NativeSyncRecoveryKit(spaceID: SpaceID(wire.space), code: wire.secret)
            self.init(
                invitationID: wire.invitation, shareURL: wire.share, replyURL: wire.reply, secret: secret,
                ownerKey: wire.owner, bookName: wire.name, role: wire.role, expiresAt: wire.expires)
        } catch {
            throw NativeSharingError.invalidLink
        }
    }

    public var text: String {
        let wire = Wire(
            space: spaceID.rawValue, invitation: invitationID, share: shareURL, reply: replyURL, secret: secret.code,
            owner: ownerKey, name: bookName, role: role, expires: expiresAt)
        do {
            return Self.prefix + Self.encode(try Self.coder.encoder.encode(wire))
        } catch {
            NativeFailureLog.record("Invitation link encoding", error)
            return ""
        }
    }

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
    public let needsInvitation: Set<String>

    public static let privateBook = Self(role: .owner, members: [], invitations: [])
    public init(
        role: NativeSpaceRole, members: [NativeShareParticipant], invitations: [Invitation],
        needsInvitation: Set<String> = []
    ) {
        self.role = role
        self.members = members
        self.invitations = invitations
        self.needsInvitation = needsInvitation
    }
}

public protocol NativeSyncAccessPreparing: Sendable {
    func prepareSync(spaceID: SpaceID, at instant: Date) async throws -> Bool
    func isMember(spaceID: SpaceID) async throws -> Bool
}
