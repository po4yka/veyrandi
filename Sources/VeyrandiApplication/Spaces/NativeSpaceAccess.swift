public import Foundation
public import VeyrandiCore

public enum NativeSpaceRole: String, Hashable, Sendable, Codable, CaseIterable {
    case owner, editor, viewer

    public var permissions: Set<SpacePermission> {
        switch self {
        case .owner: Set(SpacePermission.allCases)
        case .editor: [.read, .create, .edit, .delete, .restoreEvent]
        case .viewer: [.read]
        }
    }

    public static let invitable: [Self] = [.viewer, .editor]
}

public enum NativeSpaceAccessError: Error, Hashable, Sendable {
    case notAllowed
    case accessEnded
    case accessUnknown
}

public struct NativeSharedZone: Hashable, Sendable, Codable {
    public let owner: String
    public let name: String
    public init(owner: String, name: String) { self.owner = owner; self.name = name }
}

public struct NativeSpaceAccessRecord: Hashable, Sendable, Codable {
    public enum Standing: String, Hashable, Sendable, Codable { case active, removed, left }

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
    public let sharedZone: NativeSharedZone?
    public let invitationID: UUID?
    public var role: NativeSpaceRole
    public var standing: Standing
    public var generation: UInt64
    public var change: Change?
    public var rotationPending: Bool

    public init(
        spaceID: SpaceID, role: NativeSpaceRole, issuedAt: Date, sharedZone: NativeSharedZone? = nil,
        invitationID: UUID? = nil,
        memberID: UUID = UUID(), identityID: UUID = UUID()
    ) {
        spaceUUID = spaceID.rawValue
        self.memberID = memberID
        self.identityID = identityID
        self.issuedAt = issuedAt
        self.sharedZone = sharedZone
        self.invitationID = invitationID
        self.role = role
        standing = .active
        generation = 0
        rotationPending = false
    }

    public var spaceID: SpaceID { SpaceID(spaceUUID) }
    public var isMember: Bool { sharedZone != nil }
    public var canWrite: Bool { standing == .active && role != .viewer }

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
        do {
            let parts = try grant()
            return parts.grant.allows(
                permission, member: parts.member, at: max(instant, issuedAt), accessRevision: parts.revision)
        } catch {
            NativeFailureLog.record("Space access grant", error)
            return false
        }
    }
}

public protocol NativeSpaceAccessStore: Sendable {
    func read(spaceID: SpaceID) throws -> NativeSpaceAccessRecord?
    func save(_ record: NativeSpaceAccessRecord) throws
    func remove(spaceID: SpaceID) throws
}

public extension NativeSpaceAccessStore {
    func require(_ permission: SpacePermission, spaceID: SpaceID, at instant: Date) throws {
        try require([permission], spaceID: spaceID, at: instant)
    }

    func require(_ permissions: Set<SpacePermission>, spaceID: SpaceID, at instant: Date) throws {
        let record: NativeSpaceAccessRecord?
        do { record = try read(spaceID: spaceID) } catch { throw NativeSpaceAccessError.accessUnknown }
        guard let record else { return }
        guard record.standing == .active else { throw NativeSpaceAccessError.accessEnded }
        guard record.spaceID == spaceID else { throw NativeSpaceAccessError.accessUnknown }
        guard !permissions.isEmpty, permissions.allSatisfy({ record.allows($0, at: instant) }) else {
            throw NativeSpaceAccessError.notAllowed
        }
    }
}
