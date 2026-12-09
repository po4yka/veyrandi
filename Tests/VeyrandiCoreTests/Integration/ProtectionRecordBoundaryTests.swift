import Foundation
import Testing
import VeyrandiCore

@Suite("Protection record boundaries")
struct ProtectionRecordBoundaryTests {
    private static let created = Date(timeIntervalSince1970: 100)

    private struct Grant {
        let space = SpaceID()
        let metadata: RecordMetadata
        let epoch: SpaceKeyEpoch
        let device: DeviceAuthorization
        let grant: KeyGrant

        init(grantAccess: UInt64 = 0, deviceAccess: UInt64 = 0) throws {
            metadata = try RecordMetadata(spaceID: space, createdAt: ProtectionRecordBoundaryTests.created)
            epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
            device = try DeviceAuthorization(
                metadata: metadata, owner: .init(),
                accessRevision: .init(spaceID: space, generation: Revision(deviceAccess)))
            grant = try KeyGrant(
                metadata: metadata,
                terms: .init(
                    epoch: .init(spaceID: space, id: epoch.id),
                    recipient: .device(.init(spaceID: space, id: device.id)),
                    accessRevision: .init(spaceID: space, generation: Revision(grantAccess)),
                    validity: .init(issuedAt: ProtectionRecordBoundaryTests.created)),
                wrappedMaterial: .init(formatID: "synthetic-wrapped", bytes: Data([1])))
        }

        func validate(epoch: SpaceKeyEpoch? = nil, recipient: KeyRecipientRecord? = nil, access: UInt64) throws {
            try grant.validate(
                epoch: epoch ?? self.epoch, recipient: recipient ?? .device(device),
                accessRevision: .init(spaceID: space, generation: Revision(access)),
                at: ProtectionRecordBoundaryTests.created)
        }
    }

    @Test("A device authorization cannot hold an access revision of another space")
    func deviceAccessRevisionScope() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try DeviceAuthorization(
                metadata: metadata, owner: .init(), accessRevision: .init(spaceID: SpaceID(), generation: .initial))
        }
    }

    @Test("A device grant checked against a member record names no recipient")
    func recipientKindMismatch() throws {
        let fixture = try Grant()
        let member = SpaceMember(metadata: fixture.metadata, identityID: .init())
        let role = try RoleGrant(
            metadata: fixture.metadata,
            policy: AccessPolicy(
                member: .init(spaceID: fixture.space, id: member.id), permissions: [.read],
                accessRevision: .init(spaceID: fixture.space, generation: .initial),
                validity: .init(issuedAt: Date(timeIntervalSince1970: 0))))
        #expect(throws: DomainValidationError.missingReference("key recipient")) {
            try fixture.validate(recipient: .member(member, role), access: 0)
        }
    }

    @Test("A device grant checked against another device names no recipient")
    func otherDevice() throws {
        let fixture = try Grant()
        let other = try DeviceAuthorization(
            metadata: fixture.metadata, owner: fixture.device.owner, accessRevision: fixture.device.accessRevision)
        #expect(throws: DomainValidationError.missingReference("key recipient")) {
            try fixture.validate(recipient: .device(other), access: 0)
        }
    }

    @Test("A grant checked against another epoch names no epoch")
    func otherEpoch() throws {
        let fixture = try Grant()
        let other = SpaceKeyEpoch(metadata: fixture.metadata, generation: .initial)
        #expect(throws: DomainValidationError.missingReference("key epoch")) {
            try fixture.validate(epoch: other, access: 0)
        }
    }

    @Test("A grant issued for an older access generation is stale after the device moves to a newer one")
    func grantTermsOlderThanDevice() throws {
        try Grant(grantAccess: 1, deviceAccess: 1).validate(access: 1)
        let fixture = try Grant(grantAccess: 0, deviceAccess: 1)
        #expect(throws: KeyGrantValidationError.staleAccessRevision) { try fixture.validate(access: 1) }
    }

    @Test("An envelope cannot depend on its own object")
    func envelopeSelfDependency() throws {
        let object = UUID()
        let other = UUID()
        let epoch = ScopedReference<SpaceKeyEpoch>(spaceID: SpaceID(), id: .init())
        #expect(throws: DomainValidationError.invalidValue("self dependency")) {
            try EnvelopeDescriptor(objectID: object, revision: .initial, epoch: epoch, dependencies: [other, object])
        }
        let descriptor = try EnvelopeDescriptor(
            objectID: object, revision: Revision(2), epoch: epoch, dependencies: [other])
        #expect(descriptor.dependencies == [other])
        #expect(descriptor.revision == Revision(2))
    }

    @Test("A replica checkpoint keeps its device and pending objects in one space")
    func replicaCheckpoint() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        let device = ScopedReference<DeviceAuthorization>(spaceID: space, id: .init())
        let pending: Set<UUID> = [UUID(), UUID()]
        let checkpoint = try ReplicaCheckpoint(
            metadata: metadata, device: device, acceptedRevision: Revision(4), pendingObjects: pending)
        #expect(checkpoint.device == device)
        #expect(checkpoint.acceptedRevision == Revision(4))
        #expect(checkpoint.pendingObjects == pending)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ReplicaCheckpoint(
                metadata: metadata, device: .init(spaceID: SpaceID(), id: .init()), acceptedRevision: .initial)
        }
    }

    @Test("A sync conflict needs at least two competing revisions")
    func syncConflictRevisions() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let object = UUID()
        for revisions: Set<Revision> in [[], [.initial]] {
            #expect(throws: DomainValidationError.invalidValue("conflict revisions")) {
                try SyncConflict(metadata: metadata, objectID: object, revisions: revisions)
            }
        }
        let conflict = try SyncConflict(metadata: metadata, objectID: object, revisions: [.initial, Revision(1)])
        #expect(conflict.objectID == object)
        #expect(conflict.revisions == [.initial, Revision(1)])
    }
}
