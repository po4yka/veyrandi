import Foundation
import Testing
import VeyrandiCore

@Suite("Integration protection records")
struct SecurityRecordsTests {
    /// One creation instant for every fixture record, equal to the grant issue instant of the tests.
    static let created = Date(timeIntervalSince1970: 100)

    @Test("An empty protected payload is rejected without claiming encryption verification")
    func emptyPayload() {
        #expect(throws: DomainValidationError.self) {
            try ProtectedPayload(formatID: "synthetic-format", bytes: Data())
        }
    }

    @Test("A wrapped key grant requires its exact current epoch and access generation")
    func keyEpoch() throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: SecurityRecordsTests.created)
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
        #expect(throws: KeyGrantValidationError.recipientRevoked) {
            try grant.validate(epoch: epoch, recipient: .device(revoked), accessRevision: access, at: issuedAt)
        }
        let retired = SpaceKeyEpoch(id: epoch.id, metadata: metadata, generation: .initial, epochState: .retired)
        #expect(throws: KeyGrantValidationError.epochRetired) {
            try grant.validate(epoch: retired, recipient: .device(device), accessRevision: access, at: issuedAt)
        }
        #expect(throws: KeyGrantValidationError.staleAccessRevision) {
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
    @Test("An envelope write needs the current epoch and a historical read may use a retired one")
    func envelopeEpochPurpose() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: SecurityRecordsTests.created)
        let current = SpaceKeyEpoch(metadata: metadata, generation: .initial)
        let envelope = try EncryptedEnvelope(
            metadata: metadata,
            descriptor: .init(objectID: UUID(), revision: .initial, epoch: .init(spaceID: space, id: current.id)),
            payload: .init(formatID: "synthetic-envelope", bytes: Data([7])))
        func epoch(
            _ state: KeyEpochState, record: LifecycleState = .active, in epochSpace: SpaceID? = nil
        ) throws -> SpaceKeyEpoch {
            SpaceKeyEpoch(
                id: current.id, metadata: try RecordMetadata.fixture(spaceID: epochSpace ?? space, state: record),
                generation: .initial, epochState: state)
        }
        try envelope.require(epoch: current, purpose: .write)
        try envelope.require(epoch: current, purpose: .historicalRead)
        try envelope.require(epoch: epoch(.retired), purpose: .historicalRead)
        #expect(throws: KeyGrantValidationError.epochRetired) {
            try envelope.require(epoch: epoch(.retired), purpose: .write)
        }
        #expect(throws: KeyGrantValidationError.epochPending) {
            try envelope.require(epoch: epoch(.pending), purpose: .write)
        }
        for purpose in [EnvelopePurpose.write, .historicalRead] {
            #expect(throws: KeyGrantValidationError.epochInactive) {
                try envelope.require(epoch: epoch(.current, record: .archived), purpose: purpose)
            }
            #expect(throws: DomainValidationError.scopeMismatch) {
                try envelope.require(epoch: epoch(.current, in: SpaceID()), purpose: purpose)
            }
            #expect(throws: DomainValidationError.conflict) {
                try envelope.require(epoch: SpaceKeyEpoch(metadata: metadata, generation: .initial), purpose: purpose)
            }
        }
    }

    @Test("A member key grant checks current membership and exact recipient")
    func memberRecipient() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: SecurityRecordsTests.created)
        let access = AccessRevision(spaceID: metadata.spaceID, generation: .initial)
        let epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
        let member = SpaceMember(metadata: metadata, identityID: .init())
        let roleGrant = try roleGrant(for: member, access: access, metadata: metadata)
        let issuedAt = Date(timeIntervalSince1970: 100)
        let grant = try KeyGrant(
            metadata: metadata,
            terms: .init(
                epoch: .init(spaceID: metadata.spaceID, id: epoch.id),
                recipient: .member(.init(spaceID: metadata.spaceID, id: member.id)), accessRevision: access,
                validity: .init(issuedAt: issuedAt)),
            wrappedMaterial: .init(formatID: "synthetic-wrapped", bytes: Data([1])))
        try grant.validate(epoch: epoch, recipient: .member(member, roleGrant), accessRevision: access, at: issuedAt)
        let revoked = SpaceMember(
            id: member.id, metadata: metadata, identityID: member.identityID,
            membershipState: .revoked)
        #expect(throws: KeyGrantValidationError.recipientRevoked) {
            try grant.validate(
                epoch: epoch, recipient: .member(revoked, roleGrant), accessRevision: access, at: issuedAt)
        }
        let other = SpaceMember(metadata: metadata, identityID: .init())
        #expect(throws: DomainValidationError.missingReference("key recipient")) {
            try grant.validate(epoch: epoch, recipient: .member(other, roleGrant), accessRevision: access, at: issuedAt)
        }
    }

    @Test("Textual output of protected payloads shows the format and byte count and never the bytes")
    func payloadDescriptions() throws {
        let secret = Data([0xAB, 0xCD, 0xEF])
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: SecurityRecordsTests.created)
        let access = AccessRevision(spaceID: spaceID, generation: .initial)
        let epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
        let payload = try ProtectedPayload(formatID: "synthetic-wrapped", bytes: secret)
        let grant = try KeyGrant(
            metadata: metadata,
            terms: .init(
                epoch: .init(spaceID: spaceID, id: epoch.id),
                recipient: .device(.init(spaceID: spaceID, id: .init())), accessRevision: access,
                validity: .init(issuedAt: Date(timeIntervalSince1970: 100))),
            wrappedMaterial: payload)
        let recovery = try RecoveryDescriptor(
            metadata: metadata, epoch: .init(spaceID: spaceID, id: epoch.id), protectedMaterial: payload)
        func dumped(_ value: some Any) -> String {
            var output = ""
            dump(value, to: &output)
            return output
        }
        func outputs(_ value: some Any) -> [String] {
            [String(describing: value), String(reflecting: value), "\(value)", dumped(value)]
        }
        for value: any Any in [payload, grant, recovery] {
            for text in outputs(value) {
                let lowered = text.lowercased()
                #expect(text.contains("synthetic-wrapped"), "\(text)")
                #expect(text.contains("3 bytes") || text.contains("byteCount"), "\(text)")
                #expect(!lowered.contains("abcdef") && !lowered.contains("ab cd ef"), "\(text)")
                // Byte values print as list items or as a comma list; UUID digits never follow "- " or "[".
                let listed = ["- 171", "- 205", "- 239", "[171", "171, 205", "205, 239"]
                #expect(!listed.contains { text.contains($0) }, "\(text)")
            }
        }
        #expect(payload.bytes == secret)
    }

    private func epoch(
        _ generation: UInt64, _ state: KeyEpochState, in space: SpaceID, id: EntityID<SpaceKeyEpoch> = .init()
    ) throws -> SpaceKeyEpoch {
        SpaceKeyEpoch(
            id: id, metadata: try RecordMetadata(spaceID: space), generation: Revision(generation), epochState: state)
    }

    @Test("A valid set of epochs has one current, one pending above it and retired below it")
    func validEpochSet() throws {
        let space = SpaceID()
        try SpaceKeyEpoch.validate(epochs: [])
        try SpaceKeyEpoch.validate(epochs: [epoch(2, .current, in: space)])
        try SpaceKeyEpoch.validate(epochs: [
            epoch(0, .retired, in: space), epoch(1, .retired, in: space), epoch(2, .current, in: space),
            epoch(3, .pending, in: space),
        ])
    }

    @Test("An inconsistent set of epochs is a conflict")
    func invalidEpochSet() throws {
        let space = SpaceID()
        let shared = EntityID<SpaceKeyEpoch>()
        let sets: [(String, [SpaceKeyEpoch])] = [
            ("two current", [try epoch(1, .current, in: space), try epoch(2, .current, in: space)]),
            ("one generation", [try epoch(1, .retired, in: space), try epoch(1, .current, in: space)]),
            ("retired above current", [try epoch(1, .current, in: space), try epoch(2, .retired, in: space)]),
            ("pending below current", [try epoch(2, .current, in: space), try epoch(1, .pending, in: space)]),
            (
                "two pending",
                [
                    try epoch(2, .current, in: space), try epoch(3, .pending, in: space),
                    try epoch(4, .pending, in: space),
                ]
            ),
            ("two spaces", [try epoch(1, .current, in: space), try epoch(0, .retired, in: SpaceID())]),
            (
                "one identifier",
                [try epoch(0, .retired, in: space, id: shared), try epoch(1, .current, in: space, id: shared)]
            ),
        ]
        for (name, epochs) in sets {
            #expect(throws: DomainValidationError.conflict, "\(name)") { try SpaceKeyEpoch.validate(epochs: epochs) }
        }
    }

    /// A device grant with its fixtures; each case in `grantFailureCauses` changes one thing.
    private struct DeviceFixture {
        let space = SpaceID()
        let issuedAt = Date(timeIntervalSince1970: 100)
        let access: AccessRevision
        let epoch: SpaceKeyEpoch
        let device: DeviceAuthorization
        let grant: KeyGrant

        init(grantState: LifecycleState = .active) throws {
            let metadata = try RecordMetadata(spaceID: space, createdAt: SecurityRecordsTests.created)
            access = AccessRevision(spaceID: space, generation: .initial)
            epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
            device = try DeviceAuthorization(metadata: metadata, owner: .init(), accessRevision: access)
            grant = try KeyGrant(
                metadata: RecordMetadata.fixture(
                    spaceID: space, createdAt: SecurityRecordsTests.created, state: grantState),
                terms: .init(
                    epoch: .init(spaceID: space, id: epoch.id),
                    recipient: .device(.init(spaceID: space, id: device.id)), accessRevision: access,
                    validity: .init(issuedAt: issuedAt)),
                wrappedMaterial: .init(formatID: "synthetic-wrapped", bytes: Data([1])))
        }

        func check(
            epoch changedEpoch: SpaceKeyEpoch? = nil, device changedDevice: DeviceAuthorization? = nil,
            accessRevision: AccessRevision? = nil
        ) throws {
            try grant.validate(
                epoch: changedEpoch ?? epoch, recipient: .device(changedDevice ?? device),
                accessRevision: accessRevision ?? access, at: issuedAt)
        }
    }

    @Test("A key grant check reports each device failure cause")
    func deviceFailureCauses() throws {
        let fixture = try DeviceFixture()
        try fixture.check()
        func device(
            _ state: DeviceAccessState = .authorized, record: LifecycleState = .active
        ) throws -> DeviceAuthorization {
            try DeviceAuthorization(
                id: fixture.device.id,
                metadata: RecordMetadata.fixture(
                    spaceID: fixture.space, createdAt: SecurityRecordsTests.created, state: record),
                owner: fixture.device.owner, accessRevision: fixture.access, accessState: state)
        }
        func epoch(_ state: KeyEpochState, record: LifecycleState = .active) throws -> SpaceKeyEpoch {
            SpaceKeyEpoch(
                id: fixture.epoch.id,
                metadata: try RecordMetadata.fixture(
                    spaceID: fixture.space, createdAt: SecurityRecordsTests.created, state: record),
                generation: .initial, epochState: state)
        }
        let causes: [(KeyGrantValidationError, () throws -> Void)] = [
            (.recipientRevoked, { try fixture.check(device: device(.revoked)) }),
            (.recipientSuspended, { try fixture.check(device: device(.suspended)) }),
            (.recipientInactive, { try fixture.check(device: device(record: .archived)) }),
            (
                .staleAccessRevision,
                { try fixture.check(accessRevision: .init(spaceID: fixture.space, generation: Revision(1))) }
            ),
            (.epochRetired, { try fixture.check(epoch: epoch(.retired)) }),
            (.epochPending, { try fixture.check(epoch: epoch(.pending)) }),
            (.epochInactive, { try fixture.check(epoch: epoch(.current, record: .archived)) }),
            (.grantInactive, { try DeviceFixture(grantState: .archived).check() }),
        ]
        for (cause, run) in causes {
            #expect(throws: cause, "\(cause)") { try run() }
        }
    }

    @Test("A key grant issued more than 300 seconds before its epoch exists is rejected")
    func grantIssueTime() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: SecurityRecordsTests.created)
        let access = AccessRevision(spaceID: space, generation: .initial)
        let epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
        let device = try DeviceAuthorization(metadata: metadata, owner: .init(), accessRevision: access)
        func check(issuedAt: Date) throws {
            let grant = try KeyGrant(
                metadata: metadata,
                terms: .init(
                    epoch: .init(spaceID: space, id: epoch.id),
                    recipient: .device(.init(spaceID: space, id: device.id)), accessRevision: access,
                    validity: .init(issuedAt: issuedAt)),
                wrappedMaterial: .init(formatID: "synthetic-wrapped", bytes: Data([1])))
            try grant.validate(
                epoch: epoch, recipient: .device(device), accessRevision: access,
                at: SecurityRecordsTests.created.addingTimeInterval(1000))
        }
        #expect(throws: KeyGrantValidationError.issuedBeforeEpoch) {
            try check(issuedAt: SecurityRecordsTests.created.addingTimeInterval(-301))
        }
        try check(issuedAt: SecurityRecordsTests.created.addingTimeInterval(-300))
        try check(issuedAt: SecurityRecordsTests.created)
        try check(issuedAt: SecurityRecordsTests.created.addingTimeInterval(60))
    }

    private func roleGrant(
        for member: SpaceMember, access: AccessRevision, metadata: RecordMetadata
    ) throws -> RoleGrant {
        try RoleGrant(
            metadata: metadata,
            policy: AccessPolicy(
                member: .init(spaceID: metadata.spaceID, id: member.id), permissions: [.read],
                accessRevision: access, validity: .init(issuedAt: Date(timeIntervalSince1970: 0))))
    }

    @Test("A member grant is bound to the role grant that holds its access revision")
    func memberBinding() throws {
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: SecurityRecordsTests.created)
        let access = AccessRevision(spaceID: space, generation: .initial)
        let newer = AccessRevision(spaceID: space, generation: Revision(1))
        let epoch = SpaceKeyEpoch(metadata: metadata, generation: .initial)
        let member = SpaceMember(metadata: metadata, identityID: .init())
        let issuedAt = Date(timeIntervalSince1970: 100)
        let grant = try KeyGrant(
            metadata: metadata,
            terms: .init(
                epoch: .init(spaceID: space, id: epoch.id), recipient: .member(.init(spaceID: space, id: member.id)),
                accessRevision: access, validity: .init(issuedAt: issuedAt)),
            wrappedMaterial: .init(formatID: "synthetic-wrapped", bytes: Data([1])))
        func check(_ role: RoleGrant, revision: AccessRevision? = nil) throws {
            try grant.validate(
                epoch: epoch, recipient: .member(member, role), accessRevision: revision ?? access, at: issuedAt)
        }
        try check(roleGrant(for: member, access: access, metadata: metadata))
        #expect(throws: KeyGrantValidationError.staleAccessRevision) {
            try check(roleGrant(for: member, access: newer, metadata: metadata))
        }
        let stranger = SpaceMember(metadata: metadata, identityID: .init())
        #expect(throws: DomainValidationError.missingReference("key recipient")) {
            try check(roleGrant(for: stranger, access: access, metadata: metadata))
        }
        let archived = try RecordMetadata(spaceID: space, state: .archived)
        #expect(throws: KeyGrantValidationError.recipientInactive) {
            try check(roleGrant(for: member, access: access, metadata: archived))
        }
        let role = try roleGrant(for: member, access: access, metadata: metadata)
        let suspended = SpaceMember(
            id: member.id, metadata: metadata, identityID: member.identityID, membershipState: .suspended)
        #expect(throws: KeyGrantValidationError.recipientSuspended) {
            try grant.validate(
                epoch: epoch, recipient: .member(suspended, role), accessRevision: access, at: issuedAt)
        }
        let trashedMember = SpaceMember(id: member.id, metadata: archived, identityID: member.identityID)
        #expect(throws: KeyGrantValidationError.recipientInactive) {
            try grant.validate(
                epoch: epoch, recipient: .member(trashedMember, role), accessRevision: access, at: issuedAt)
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try check(role, revision: .init(spaceID: SpaceID(), generation: .initial))
        }
    }

    @Test("A device grant rejects an access revision from another space")
    func deviceAccessRevisionSpace() throws {
        let fixture = try DeviceFixture()
        #expect(throws: DomainValidationError.scopeMismatch) {
            try fixture.check(accessRevision: .init(spaceID: SpaceID(), generation: .initial))
        }
    }
}
