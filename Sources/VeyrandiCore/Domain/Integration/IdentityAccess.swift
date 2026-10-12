public import Foundation

public struct LocalIdentity: Hashable, DomainEntity {
    public static let stableTag = "LocalIdentity"
    public let id: EntityID<Self>
    public let displayName: String

    public init(id: EntityID<Self> = .init(), displayName: String) throws {
        guard !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("identity name")
        }
        self.id = id
        self.displayName = displayName
    }
}

public enum SpacePermission: String, Hashable, Sendable, CaseIterable {
    case read, create, edit, delete, invite, export, restore
}

public enum MembershipState: Hashable, Sendable {
    case active, suspended, revoked
}

public struct SpaceMember: Hashable, DomainEntity {
    public static let stableTag = "SpaceMember"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let identityID: EntityID<LocalIdentity>
    public let membershipState: MembershipState

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        identityID: EntityID<LocalIdentity>, membershipState: MembershipState = .active
    ) {
        self.id = id
        self.metadata = metadata
        self.identityID = identityID
        self.membershipState = membershipState
    }
}

public struct GrantValidity: Hashable, Sendable {
    public let issuedAt: Date
    public let expiresAt: Date?

    public init(issuedAt: Date, expiresAt: Date? = nil) throws {
        guard issuedAt.timeIntervalSinceReferenceDate.isFinite,
            expiresAt.map({ $0.timeIntervalSinceReferenceDate.isFinite && $0 > issuedAt }) ?? true
        else {
            throw DomainValidationError.invalidValue("grant interval")
        }
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
    }

    public func requireValid(at instant: Date) throws {
        try IntegrationValidation.requireFinite(instant, field: "grant check instant")
        guard instant >= issuedAt else { throw DomainValidationError.invalidState("grant not issued") }
        if let expiresAt, instant >= expiresAt { throw DomainValidationError.expired }
    }
}

public struct AccessRevision: Hashable, Sendable {
    public let spaceID: SpaceID
    public let generation: Revision

    public init(spaceID: SpaceID, generation: Revision) {
        self.spaceID = spaceID
        self.generation = generation
    }
}

public struct AccessPolicy: Hashable, Sendable {
    public let member: ScopedReference<SpaceMember>
    public let permissions: Set<SpacePermission>
    public let accessRevision: AccessRevision
    public let validity: GrantValidity

    public init(
        member: ScopedReference<SpaceMember>, permissions: Set<SpacePermission>,
        accessRevision: AccessRevision, validity: GrantValidity
    ) throws {
        try member.require(spaceID: accessRevision.spaceID)
        guard !permissions.isEmpty else { throw DomainValidationError.invalidValue("empty permissions") }
        self.member = member
        self.permissions = permissions
        self.accessRevision = accessRevision
        self.validity = validity
    }
}

/// Product rights only. This record does not prove enforcement by a remote service.
public struct RoleGrant: Hashable, DomainEntity {
    public static let stableTag = "RoleGrant"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let policy: AccessPolicy

    public init(id: EntityID<Self> = .init(), metadata: RecordMetadata, policy: AccessPolicy) throws {
        try policy.member.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.policy = policy
    }

    public func allows(
        _ permission: SpacePermission, member: SpaceMember, at instant: Date, accessRevision: AccessRevision
    ) -> Bool {
        guard member.id == policy.member.id, member.metadata.spaceID == metadata.spaceID,
            member.metadata.state == .active, member.membershipState == .active,
            metadata.state == .active, policy.accessRevision == accessRevision,
            policy.permissions.contains(permission)
        else { return false }
        do {
            try policy.validity.requireValid(at: instant)
            return true
        } catch {
            return false
        }
    }
}

public enum InvitationState: Hashable, Sendable {
    case pending, accepted(member: ScopedReference<SpaceMember>), revoked
}

public struct InvitationTerms: Hashable, Sendable {
    public let inviter: ScopedReference<SpaceMember>
    public let recipientIdentity: EntityID<LocalIdentity>?
    public let permissions: Set<SpacePermission>
    public let validity: GrantValidity

    public init(
        inviter: ScopedReference<SpaceMember>, recipientIdentity: EntityID<LocalIdentity>? = nil,
        permissions: Set<SpacePermission>, validity: GrantValidity
    ) throws {
        guard !permissions.isEmpty else { throw DomainValidationError.invalidValue("invitation permissions") }
        guard validity.expiresAt != nil else { throw DomainValidationError.invalidValue("invitation expiry") }
        self.inviter = inviter
        self.recipientIdentity = recipientIdentity
        self.permissions = permissions
        self.validity = validity
    }
}

public struct SpaceInvitation: Hashable, DomainEntity {
    public static let stableTag = "SpaceInvitation"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let terms: InvitationTerms
    public let invitationState: InvitationState

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        terms: InvitationTerms, invitationState: InvitationState = .pending
    ) throws {
        try terms.inviter.require(spaceID: metadata.spaceID)
        if case .accepted(let member) = invitationState { try member.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.terms = terms
        self.invitationState = invitationState
    }

    public func requireAcceptable(at instant: Date) throws {
        guard metadata.state == .active, invitationState == .pending else {
            throw DomainValidationError.invalidState("invitation not pending")
        }
        try terms.validity.requireValid(at: instant)
    }

    /// Check that the inviter may still invite these permissions and that this identity may accept.
    /// This method does not prove remote enforcement. It also does not change the invitation state.
    public func validate(
        inviter: SpaceMember, inviterGrant: RoleGrant, accepting identity: EntityID<LocalIdentity>,
        accessRevision: AccessRevision, at instant: Date
    ) throws {
        guard inviter.id == terms.inviter.id else { throw DomainValidationError.missingReference("inviter") }
        try inviter.metadata.require(spaceID: metadata.spaceID)
        try inviterGrant.metadata.require(spaceID: metadata.spaceID)
        guard inviterGrant.allows(.invite, member: inviter, at: instant, accessRevision: accessRevision) else {
            throw DomainValidationError.invalidState("inviter lacks invite right")
        }
        guard terms.permissions.isSubset(of: inviterGrant.policy.permissions) else {
            throw DomainValidationError.invalidValue("invitation permissions")
        }
        if let recipient = terms.recipientIdentity, recipient != identity {
            throw DomainValidationError.scopeMismatch
        }
        try requireAcceptable(at: instant)
    }
}
