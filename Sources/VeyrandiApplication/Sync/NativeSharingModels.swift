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
    public let sealedOwner: Data
    public let sealedTerms: Data
    public var keys: [Int: NativeSyncKeyRecord]

    public init(sealedOwner: Data, sealedTerms: Data, keys: [Int: NativeSyncKeyRecord]) {
        self.sealedOwner = sealedOwner
        self.sealedTerms = sealedTerms
        self.keys = keys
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
    func participants(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> [NativeShareParticipant]
    func addParticipant(
        _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
    ) async throws -> (participantID: String, shareURL: URL)
    func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) async throws
    func removeParticipant(_ participantID: String, spaceID: SpaceID) async throws
    func directory(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> NativeShareDirectory?
    func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) async throws

    func preview(shareURL: URL) async throws -> NativeSharePreview
    func accept(shareURL: URL) async throws -> NativeSharedZone
    func currentRole(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws -> NativeSpaceRole?
    func leave(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws
}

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

    public init(text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= Self.maximumLength, let components = URLComponents(string: trimmed),
            components.scheme == Self.scheme, components.host == Self.host, components.path.isEmpty,
            components.query == nil, let fragment = components.fragment, let data = Self.decode(fragment)
        else { throw NativeSharingError.invalidLink }
        do {
            let wire = try Self.coder.decoder.decode(Wire.self, from: data)
            guard wire.share.scheme == "https", wire.role != .owner, !wire.name.isEmpty else {
                throw NativeSharingError.invalidLink
            }
            let secret = try NativeSyncRecoveryKit(spaceID: SpaceID(wire.space), code: wire.secret)
            self.init(
                invitationID: wire.invitation, shareURL: wire.share, secret: secret, bookName: wire.name,
                role: wire.role, expiresAt: wire.expires)
        } catch {
            throw NativeSharingError.invalidLink
        }
    }

    public var text: String {
        let wire = Wire(
            space: spaceID.rawValue, invitation: invitationID, share: shareURL, secret: secret.code, name: bookName,
            role: role, expires: expiresAt)
        do {
            return "\(Self.scheme)://\(Self.host)#\(Self.encode(try Self.coder.encoder.encode(wire)))"
        } catch {
            NativeFailureLog.record("Invitation link encoding", error)
            return ""
        }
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

public protocol NativeSyncAccessPreparing: Sendable {
    func prepareSync(spaceID: SpaceID, at instant: Date) async throws -> Bool
    func refreshKeys(spaceID: SpaceID) async throws
    func isMember(spaceID: SpaceID) async throws -> Bool
}
