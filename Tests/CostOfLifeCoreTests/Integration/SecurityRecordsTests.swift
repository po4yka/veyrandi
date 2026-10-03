import CostOfLifeCore
import Foundation
import Testing

@Suite("Integration protection records")
struct SecurityRecordsTests {
    @Test("An empty protected payload is rejected without claiming encryption verification")
    func emptyPayload() {
        #expect(throws: DomainValidationError.self) {
            try ProtectedPayload(formatID: "synthetic-format", bytes: Data())
        }
    }

    @Test("A wrapped key grant requires its exact current epoch and access generation")
    func keyEpoch() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID)
        let access = AccessRevision(spaceID: spaceID, generation: .initial)
        let epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
        let device = try DeviceAuthorization(metadata: metadata, owner: .init(), accessRevision: access)
        let issuedAt = Date(timeIntervalSince1970: 100)
        let grant = try KeyGrant(
            metadata: metadata,
            terms: .init(
                epoch: .init(spaceID: spaceID, id: epoch.id),
                recipient: .device(.init(spaceID: spaceID, id: device.id)), accessRevision: access,
                validity: .init(issuedAt: issuedAt)
            ),
            wrappedMaterial: .init(formatID: "synthetic-wrapped", bytes: Data([1, 2, 3]))
        )
        try grant.validate(epoch: epoch, recipient: .device(device), accessRevision: access, at: issuedAt)
        let revoked = try DeviceAuthorization(
            id: device.id, metadata: metadata, owner: device.owner,
            accessRevision: access, accessState: .revoked)
        #expect(throws: DomainValidationError.self) {
            try grant.validate(epoch: epoch, recipient: .device(revoked), accessRevision: access, at: issuedAt)
        }
        let retired = SpaceKeyEpoch(id: epoch.id, metadata: metadata, generation: .initial, epochState: .retired)
        #expect(throws: DomainValidationError.conflict) {
            try grant.validate(epoch: retired, recipient: .device(device), accessRevision: access, at: issuedAt)
        }
        #expect(throws: DomainValidationError.conflict) {
            try grant.validate(
                epoch: epoch, recipient: .device(device),
                accessRevision: .init(spaceID: spaceID, generation: Revision(1)), at: issuedAt
            )
        }
    }

    @Test("An encrypted envelope cannot carry an epoch from another space")
    func envelopeScope() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        #expect(throws: DomainValidationError.scopeMismatch) {
            try EncryptedEnvelope(
                metadata: metadata,
                descriptor: .init(objectID: UUID(), revision: .initial, epoch: .init(spaceID: SpaceID(), id: .init())),
                payload: .init(formatID: "synthetic-envelope", bytes: Data([7]))
            )
        }
    }
    @Test("A member key grant checks current membership and exact recipient")
    func memberRecipient() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let access = AccessRevision(spaceID: metadata.spaceID, generation: .initial)
        let epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
        let member = SpaceMember(metadata: metadata, identityID: .init())
        let issuedAt = Date(timeIntervalSince1970: 100)
        let grant = try KeyGrant(
            metadata: metadata,
            terms: .init(
                epoch: .init(spaceID: metadata.spaceID, id: epoch.id),
                recipient: .member(.init(spaceID: metadata.spaceID, id: member.id)), accessRevision: access,
                validity: .init(issuedAt: issuedAt)),
            wrappedMaterial: .init(formatID: "synthetic-wrapped", bytes: Data([1])))
        try grant.validate(epoch: epoch, recipient: .member(member), accessRevision: access, at: issuedAt)
        let revoked = SpaceMember(
            id: member.id, metadata: metadata, identityID: member.identityID,
            membershipState: .revoked)
        #expect(throws: DomainValidationError.self) {
            try grant.validate(epoch: epoch, recipient: .member(revoked), accessRevision: access, at: issuedAt)
        }
        let other = SpaceMember(metadata: metadata, identityID: .init())
        #expect(throws: DomainValidationError.self) {
            try grant.validate(epoch: epoch, recipient: .member(other), accessRevision: access, at: issuedAt)
        }
    }

}
