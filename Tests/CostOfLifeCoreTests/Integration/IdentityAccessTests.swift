import CostOfLifeCore
import Foundation
import Testing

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

}
