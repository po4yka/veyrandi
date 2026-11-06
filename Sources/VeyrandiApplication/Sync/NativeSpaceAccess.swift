public import Foundation
public import VeyrandiCore

/// The roles that a CloudKit zone share can enforce: read-write, read-only, and the owner who holds the recovery kit.
/// Per-author edit rules, and an administrator who invites without the kit, are not enforceable, so they do not ship.
public enum NativeSpaceRole: String, Hashable, Sendable, Codable, CaseIterable {
    case owner, editor, viewer

    public var permissions: Set<SpacePermission> {
        switch self {
        case .owner: Set(SpacePermission.allCases)
        case .editor: [.read, .create, .edit, .delete]
        case .viewer: [.read]
        }
    }

    /// A person can invite only these roles; ownership does not move through an invitation.
    public static let invitable: [Self] = [.viewer, .editor]
}

public enum NativeSpaceAccessError: Error, Hashable, Sendable {
    /// The current role of this person does not hold the permission.
    case notAllowed
    /// The owner removed this person, or this person left. The local copy stays readable.
    case accessEnded
    /// The access record cannot be read, so no write can prove its authority.
    case accessUnknown
}

/// The access of this person to one book on this device. A private book has no record: its local person owns it.
/// CloudKit decides what reaches other people; this record stops local work that CloudKit would refuse.
public struct NativeSpaceAccessRecord: Hashable, Sendable, Codable {
    public enum Standing: String, Hashable, Sendable, Codable { case active, removed, left }

    /// An access change that the person has not acknowledged yet.
    public struct Change: Hashable, Sendable, Codable {
        public let previousRole: NativeSpaceRole
        public let changedAt: Date
        public init(previousRole: NativeSpaceRole, changedAt: Date) {
            self.previousRole = previousRole
            self.changedAt = changedAt
        }
    }

    public let spaceUUID: UUID
    public let memberID: UUID
    public let identityID: UUID
    public let issuedAt: Date
    /// The account of the zone in iCloud. Nil for the owner, whose zone is in the private database.
    public let zoneOwner: String?
    /// The invitation that this person joined with. Nil for the owner.
    public let invitationID: UUID?
    public var role: NativeSpaceRole
    public var standing: Standing
    public var generation: UInt64
    public var change: Change?
    /// A removal that has not finished its key rotation. It runs again before the next sync.
    public var rotationPending: Bool

    public init(
        spaceID: SpaceID, role: NativeSpaceRole, issuedAt: Date, zoneOwner: String? = nil, invitationID: UUID? = nil,
        memberID: UUID = UUID(), identityID: UUID = UUID()
    ) {
        spaceUUID = spaceID.rawValue
        self.memberID = memberID
        self.identityID = identityID
        self.issuedAt = issuedAt
        self.zoneOwner = zoneOwner
        self.invitationID = invitationID
        self.role = role
        standing = .active
        generation = 0
        rotationPending = false
    }

    public var spaceID: SpaceID { SpaceID(spaceUUID) }
    public var isMember: Bool { zoneOwner != nil }
    public var canWrite: Bool { standing == .active && role != .viewer }

    /// The Core records of this access, so one rule decides every permission.
    func grant() throws -> (member: SpaceMember, grant: RoleGrant, revision: AccessRevision) {
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: issuedAt)
        let member = SpaceMember(
            id: .init(memberID), metadata: metadata, identityID: .init(identityID),
            membershipState: standing == .active ? .active : .revoked)
        let revision = AccessRevision(spaceID: spaceID, generation: Revision(generation))
        let policy = try AccessPolicy(
            member: .init(spaceID: spaceID, id: member.id), permissions: role.permissions,
            accessRevision: revision, validity: .init(issuedAt: issuedAt))
        return (member, try RoleGrant(metadata: metadata, policy: policy), revision)
    }

    public func allows(_ permission: SpacePermission, at instant: Date) -> Bool {
        guard let parts = try? grant() else { return false }
        return parts.grant.allows(
            permission, member: parts.member, at: max(instant, issuedAt), accessRevision: parts.revision)
    }
}

/// The access record of each book on this device. A read that fails throws, and a failed read never allows a write.
public protocol NativeSpaceAccessStore: Sendable {
    func read(spaceID: SpaceID) throws -> NativeSpaceAccessRecord?
    func save(_ record: NativeSpaceAccessRecord) throws
    func remove(spaceID: SpaceID) throws
}

public extension NativeSpaceAccessStore {
    /// The one check of the write boundary. A book without a record is private to its local person.
    func require(_ permission: SpacePermission, spaceID: SpaceID, at instant: Date) throws {
        let record: NativeSpaceAccessRecord?
        do { record = try read(spaceID: spaceID) } catch { throw NativeSpaceAccessError.accessUnknown }
        guard let record else { return }
        guard record.standing == .active else { throw NativeSpaceAccessError.accessEnded }
        guard record.allows(permission, at: instant) else { throw NativeSpaceAccessError.notAllowed }
    }
}
