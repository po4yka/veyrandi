import Foundation
import Testing
import VeyrandiCore

@Suite("Integration identity and access")
struct IdentityAccessTests {
    @Test("An expired role grant cannot authorize a write")
    func expiredRoleGrant() throws {
        let spaceID = SpaceID()
        let issuedAt = Date(timeIntervalSince1970: 100)
        let expiresAt = Date(timeIntervalSince1970: 200)
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: issuedAt)
        let accessRevision = AccessRevision(spaceID: spaceID, generation: .initial)
        let member = SpaceMember(metadata: metadata, identityID: .init())
        let policy = try AccessPolicy(
            member: .init(spaceID: spaceID, id: member.id), permissions: [.read, .create],
            accessRevision: accessRevision,
            validity: .init(issuedAt: issuedAt, expiresAt: expiresAt)
        )
        let grant = try RoleGrant(metadata: metadata, policy: policy)
        #expect(grant.allows(.create, member: member, at: issuedAt, accessRevision: accessRevision))
        #expect(!grant.allows(.create, member: member, at: expiresAt, accessRevision: accessRevision))
    }

    @Test("Grant validity rejects nonfinite issuance instants")
    func nonfiniteIssuance() {
        #expect(throws: DomainValidationError.self) {
            try GrantValidity(issuedAt: Date(timeIntervalSince1970: .infinity))
        }
    }

    @Test("Current membership revocation blocks a recorded role grant")
    func revokedMember() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let member = SpaceMember(metadata: metadata, identityID: .init())
        let access = AccessRevision(spaceID: metadata.spaceID, generation: .initial)
        let issuedAt = Date(timeIntervalSince1970: 100)
        let grant = try RoleGrant(
            metadata: metadata,
            policy: .init(
                member: .init(spaceID: metadata.spaceID, id: member.id), permissions: [.read],
                accessRevision: access, validity: .init(issuedAt: issuedAt)))
        #expect(grant.allows(.read, member: member, at: issuedAt, accessRevision: access))
        let revoked = SpaceMember(
            id: member.id, metadata: metadata, identityID: member.identityID,
            membershipState: .revoked)
        #expect(!grant.allows(.read, member: revoked, at: issuedAt, accessRevision: access))
    }

    @Test("Open-ended grants reject nonfinite check instants")
    func nonfiniteCheck() throws {
        let validity = try GrantValidity(issuedAt: Date(timeIntervalSince1970: 100))
        #expect(throws: DomainValidationError.self) {
            try validity.requireValid(at: Date(timeIntervalSince1970: .infinity))
        }
    }

    @Test("A role grant allows a permission only for the matching active member, revision and time")
    func allowsMatrix() throws {
        let spaceID = SpaceID()
        let issuedAt = Date(timeIntervalSince1970: 100)
        let expiresAt = Date(timeIntervalSince1970: 200)
        let access = AccessRevision(spaceID: spaceID, generation: .initial)
        let later = Date().addingTimeInterval(3600)
        func metadata(_ space: SpaceID = spaceID, _ state: LifecycleState = .active) throws -> RecordMetadata {
            try RecordMetadata.fixture(spaceID: space, createdAt: issuedAt, state: state)
        }
        let member = SpaceMember(metadata: try metadata(), identityID: .init())
        func grant(state: LifecycleState = .active) throws -> RoleGrant {
            try RoleGrant(
                metadata: metadata(spaceID, state),
                policy: .init(
                    member: .init(spaceID: spaceID, id: member.id), permissions: [.read, .create],
                    accessRevision: access, validity: .init(issuedAt: issuedAt, expiresAt: expiresAt)))
        }
        let active = try grant()
        #expect(active.allows(.read, member: member, at: issuedAt, accessRevision: access))
        #expect(active.allows(.create, member: member, at: Date(timeIntervalSince1970: 199), accessRevision: access))
        // A permission outside the set.
        #expect(!active.allows(.delete, member: member, at: issuedAt, accessRevision: access))
        // Time: before issuance, at expiry, after expiry.
        let early = Date(timeIntervalSince1970: 99)
        #expect(!active.allows(.read, member: member, at: early, accessRevision: access))
        #expect(!active.allows(.read, member: member, at: expiresAt, accessRevision: access))
        #expect(!active.allows(.read, member: member, at: later, accessRevision: access))
        // Revision: another generation and another space.
        let newer = AccessRevision(spaceID: spaceID, generation: Revision(2))
        #expect(!active.allows(.read, member: member, at: issuedAt, accessRevision: newer))
        let foreignRevision = AccessRevision(spaceID: SpaceID(), generation: .initial)
        #expect(!active.allows(.read, member: member, at: issuedAt, accessRevision: foreignRevision))
        // Member: suspended, another ID, another space, archived and trashed.
        let suspended = SpaceMember(
            id: member.id, metadata: try metadata(), identityID: member.identityID, membershipState: .suspended)
        #expect(!active.allows(.read, member: suspended, at: issuedAt, accessRevision: access))
        let other = SpaceMember(metadata: try metadata(), identityID: member.identityID)
        #expect(!active.allows(.read, member: other, at: issuedAt, accessRevision: access))
        let foreign = SpaceMember(id: member.id, metadata: try metadata(SpaceID()), identityID: member.identityID)
        #expect(!active.allows(.read, member: foreign, at: issuedAt, accessRevision: access))
        for state in [LifecycleState.archived, .trashed(removedAt: later)] {
            let inactive = SpaceMember(
                id: member.id, metadata: try metadata(spaceID, state), identityID: member.identityID)
            #expect(!active.allows(.read, member: inactive, at: issuedAt, accessRevision: access))
            #expect(!(try grant(state: state)).allows(.read, member: member, at: issuedAt, accessRevision: access))
        }
    }

    @Test("A grant interval must end after it starts")
    func grantInterval() throws {
        let issuedAt = Date(timeIntervalSince1970: 100)
        #expect(throws: DomainValidationError.invalidValue("grant interval")) {
            try GrantValidity(issuedAt: issuedAt, expiresAt: issuedAt)
        }
        #expect(throws: DomainValidationError.invalidValue("grant interval")) {
            try GrantValidity(issuedAt: issuedAt, expiresAt: Date(timeIntervalSince1970: 50))
        }
        #expect(throws: DomainValidationError.invalidValue("grant interval")) {
            try GrantValidity(issuedAt: issuedAt, expiresAt: Date(timeIntervalSince1970: .infinity))
        }
        _ = try GrantValidity(issuedAt: issuedAt, expiresAt: Date(timeIntervalSince1970: 101))
    }

    @Test("An invitation must expire")
    func invitationExpiry() throws {
        let spaceID = SpaceID()
        let inviter = ScopedReference<SpaceMember>(spaceID: spaceID, id: .init())
        let issuedAt = Date(timeIntervalSince1970: 100)
        #expect(throws: DomainValidationError.invalidValue("invitation expiry")) {
            try InvitationTerms(inviter: inviter, permissions: [.read], validity: .init(issuedAt: issuedAt))
        }
        let terms = try InvitationTerms(
            inviter: inviter, permissions: [.read],
            validity: .init(issuedAt: issuedAt, expiresAt: Date(timeIntervalSince1970: 200)))
        #expect(terms.validity.expiresAt == Date(timeIntervalSince1970: 200))
    }

    @Test("Only a pending, active, issued and unexpired invitation is acceptable")
    func invitationAcceptable() throws {
        let spaceID = SpaceID()
        let inviter = ScopedReference<SpaceMember>(spaceID: spaceID, id: .init())
        let issuedAt = Date(timeIntervalSince1970: 100)
        let expiresAt = Date(timeIntervalSince1970: 200)
        let terms = try InvitationTerms(
            inviter: inviter, permissions: [.read], validity: .init(issuedAt: issuedAt, expiresAt: expiresAt))
        func invitation(
            _ state: InvitationState = .pending, lifecycle: LifecycleState = .active
        ) throws -> SpaceInvitation {
            try SpaceInvitation(
                metadata: RecordMetadata.fixture(spaceID: spaceID, createdAt: issuedAt, state: lifecycle), terms: terms,
                invitationState: state)
        }
        let pending = try invitation()
        try pending.requireAcceptable(at: issuedAt)
        try pending.requireAcceptable(at: Date(timeIntervalSince1970: 199))
        #expect(throws: DomainValidationError.expired) { try pending.requireAcceptable(at: expiresAt) }
        #expect(throws: DomainValidationError.invalidState("grant not issued")) {
            try pending.requireAcceptable(at: Date(timeIntervalSince1970: 99))
        }
        let member = ScopedReference<SpaceMember>(spaceID: spaceID, id: .init())
        let rejected = [
            try invitation(.accepted(member: member)), try invitation(.revoked),
            try invitation(lifecycle: .archived),
            try invitation(lifecycle: .trashed(removedAt: Date().addingTimeInterval(3600))),
        ]
        for invitation in rejected {
            #expect(throws: DomainValidationError.invalidState("invitation not pending")) {
                try invitation.requireAcceptable(at: issuedAt)
            }
        }
    }

    @Test(
        "An invitation needs an active inviter with the invite right, a subset of permissions and the named recipient")
    func invitationAuthority() throws {
        let spaceID = SpaceID()
        let issuedAt = Date(timeIntervalSince1970: 100)
        let expiresAt = Date(timeIntervalSince1970: 200)
        let now = Date(timeIntervalSince1970: 150)
        let access = AccessRevision(spaceID: spaceID, generation: .initial)
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: issuedAt)
        let inviter = SpaceMember(metadata: metadata, identityID: .init())
        func grant(
            _ permissions: Set<SpacePermission>, for member: SpaceMember? = nil,
            revision: AccessRevision? = nil
        ) throws -> RoleGrant {
            try RoleGrant(
                metadata: metadata,
                policy: .init(
                    member: .init(spaceID: spaceID, id: (member ?? inviter).id), permissions: permissions,
                    accessRevision: revision ?? access,
                    validity: .init(issuedAt: issuedAt, expiresAt: Date(timeIntervalSince1970: 300))))
        }
        func invitation(
            permissions: Set<SpacePermission> = [.read], recipient: EntityID<LocalIdentity>? = nil
        ) throws -> SpaceInvitation {
            try SpaceInvitation(
                metadata: metadata,
                terms: InvitationTerms(
                    inviter: .init(spaceID: spaceID, id: inviter.id), recipientIdentity: recipient,
                    permissions: permissions, validity: .init(issuedAt: issuedAt, expiresAt: expiresAt)))
        }
        let anyone = EntityID<LocalIdentity>()
        let inviterGrant = try grant([.read, .create, .invite])

        // An open invitation inside the inviter authority passes for any identity.
        try invitation().validate(
            inviter: inviter, inviterGrant: inviterGrant, accepting: anyone, accessRevision: access, at: now)
        // A named invitation passes for the named recipient only.
        let named = EntityID<LocalIdentity>()
        let namedInvitation = try invitation(permissions: [.read, .create], recipient: named)
        try namedInvitation.validate(
            inviter: inviter, inviterGrant: inviterGrant, accepting: named, accessRevision: access, at: now)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try namedInvitation.validate(
                inviter: inviter, inviterGrant: inviterGrant, accepting: anyone, accessRevision: access, at: now)
        }
        // The inviter needs the invite right.
        let noInvite = try grant([.read, .create])
        #expect(throws: DomainValidationError.invalidState("inviter lacks invite right")) {
            try invitation().validate(
                inviter: inviter, inviterGrant: noInvite, accepting: anyone, accessRevision: access, at: now)
        }
        // The invitation cannot grant a permission the inviter does not hold.
        #expect(throws: DomainValidationError.invalidValue("invitation permissions")) {
            try invitation(permissions: [.read, .delete]).validate(
                inviter: inviter, inviterGrant: inviterGrant, accepting: anyone, accessRevision: access, at: now)
        }
        // A revoked inviter cannot invite.
        let revoked = SpaceMember(
            id: inviter.id, metadata: metadata, identityID: inviter.identityID, membershipState: .revoked)
        #expect(throws: DomainValidationError.invalidState("inviter lacks invite right")) {
            try invitation().validate(
                inviter: revoked, inviterGrant: inviterGrant, accepting: anyone, accessRevision: access, at: now)
        }
        // A stale access revision fails.
        let newer = AccessRevision(spaceID: spaceID, generation: Revision(2))
        #expect(throws: DomainValidationError.invalidState("inviter lacks invite right")) {
            try invitation().validate(
                inviter: inviter, inviterGrant: inviterGrant, accepting: anyone, accessRevision: newer, at: now)
        }
        // Another member is not the inviter.
        let stranger = SpaceMember(metadata: metadata, identityID: .init())
        #expect(throws: DomainValidationError.missingReference("inviter")) {
            try invitation().validate(
                inviter: stranger, inviterGrant: inviterGrant, accepting: anyone, accessRevision: access, at: now)
        }
        // The pending, expiry and lifecycle checks still apply.
        #expect(throws: DomainValidationError.expired) {
            try invitation().validate(
                inviter: inviter, inviterGrant: inviterGrant, accepting: anyone, accessRevision: access,
                at: expiresAt)
        }
    }
}
