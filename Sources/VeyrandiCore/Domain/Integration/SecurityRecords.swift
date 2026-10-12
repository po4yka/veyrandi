public import Foundation

/// Opaque protected bytes and public format identity. No cryptographic verification occurs here.
public struct ProtectedPayload: Hashable, Sendable {
    public let formatID: String
    public let bytes: Data

    public init(formatID: String, bytes: Data) throws {
        guard !formatID.isEmpty, !bytes.isEmpty else {
            throw DomainValidationError.invalidValue("empty protected payload")
        }
        self.formatID = formatID
        self.bytes = bytes
    }
}

/// Every textual form shows the format identifier and the byte count only, so logs and test output never carry
/// wrapped key or recovery bytes. `Hashable` and `Equatable` still compare the bytes.
extension ProtectedPayload: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    public var description: String { "ProtectedPayload(formatID: \(formatID), \(bytes.count) bytes)" }
    public var debugDescription: String { description }
    public var customMirror: Mirror {
        Mirror(self, children: ["formatID": formatID, "byteCount": bytes.count], displayStyle: .struct)
    }
}

public enum DeviceAccessState: Hashable, Sendable {
    case authorized, suspended, revoked
}

public struct DeviceAuthorization: Hashable, DomainEntity {
    public static let stableTag = "DeviceAuthorization"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let owner: EntityID<LocalIdentity>
    public let accessRevision: AccessRevision
    public let accessState: DeviceAccessState

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, owner: EntityID<LocalIdentity>,
        accessRevision: AccessRevision, accessState: DeviceAccessState = .authorized
    ) throws {
        guard accessRevision.spaceID == metadata.spaceID else { throw DomainValidationError.scopeMismatch }
        self.id = id
        self.metadata = metadata
        self.owner = owner
        self.accessRevision = accessRevision
        self.accessState = accessState
    }
}

/// `pending` stands for a rotation that started and has not finished. A pending epoch cannot back a key grant.
public enum KeyEpochState: Hashable, Sendable {
    case current, pending, retired
}

public struct SpaceKeyEpoch: Hashable, DomainEntity {
    public static let stableTag = "SpaceKeyEpoch"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let generation: Revision
    public let epochState: KeyEpochState

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        generation: Revision, epochState: KeyEpochState = .current
    ) {
        self.id = id
        self.metadata = metadata
        self.generation = generation
        self.epochState = epochState
    }

    /// Checks the epochs of one space as a set: one space, unique identifiers and generations, at most one current
    /// and one pending epoch, retired generations below the current one and a pending generation above it.
    public static func validate(epochs: [SpaceKeyEpoch]) throws {
        guard Set(epochs.map(\.metadata.spaceID)).count <= 1,
            Set(epochs.map(\.id)).count == epochs.count,
            Set(epochs.map(\.generation)).count == epochs.count
        else { throw DomainValidationError.conflict }
        let current = epochs.filter { $0.epochState == .current }
        let pending = epochs.filter { $0.epochState == .pending }
        guard current.count <= 1, pending.count <= 1 else { throw DomainValidationError.conflict }
        guard let generation = current.first?.generation else { return }
        let retiredAbove = epochs.contains { $0.epochState == .retired && $0.generation > generation }
        let pendingBelow = pending.contains { $0.generation < generation }
        guard !retiredAbove, !pendingBelow else { throw DomainValidationError.conflict }
    }
}

public enum KeyRecipient: Hashable, Sendable {
    case device(ScopedReference<DeviceAuthorization>)
    case member(ScopedReference<SpaceMember>)

    public func require(spaceID: SpaceID) throws {
        switch self {
        case .device(let reference): try reference.require(spaceID: spaceID)
        case .member(let reference): try reference.require(spaceID: spaceID)
        }
    }
}

/// Current local records supplied by the caller, without remote proof. A member is bound to the role grant that
/// holds its access revision.
public enum KeyRecipientRecord: Hashable, Sendable {
    case device(DeviceAuthorization)
    case member(SpaceMember, RoleGrant)
}

public struct KeyGrantTerms: Hashable, Sendable {
    public let epoch: ScopedReference<SpaceKeyEpoch>
    public let recipient: KeyRecipient
    public let accessRevision: AccessRevision
    public let validity: GrantValidity

    public init(
        epoch: ScopedReference<SpaceKeyEpoch>, recipient: KeyRecipient,
        accessRevision: AccessRevision, validity: GrantValidity
    ) throws {
        try epoch.require(spaceID: accessRevision.spaceID)
        try recipient.require(spaceID: accessRevision.spaceID)
        self.epoch = epoch
        self.recipient = recipient
        self.accessRevision = accessRevision
        self.validity = validity
    }
}

/// The cause of a failed key grant or envelope epoch check. Missing references and expiry keep `DomainValidationError`.
public enum KeyGrantValidationError: Error, Hashable, Sendable {
    case recipientRevoked, recipientSuspended, recipientInactive, staleAccessRevision
    case epochRetired, epochPending, epochInactive, grantInactive, issuedBeforeEpoch
}

public struct KeyGrant: Hashable, DomainEntity {
    public static let stableTag = "KeyGrant"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let terms: KeyGrantTerms
    public let wrappedMaterial: ProtectedPayload

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        terms: KeyGrantTerms, wrappedMaterial: ProtectedPayload
    ) throws {
        try terms.epoch.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.terms = terms
        self.wrappedMaterial = wrappedMaterial
    }

    /// Allowed clock skew between the device that issues a grant and the record time of its epoch. A grant comes from
    /// another device clock, so a strict comparison would reject honest grants. This is a conservative round bound,
    /// not a protocol value.
    static let issueTimeTolerance: TimeInterval = 300

    /// Check local references, epoch, access generation, issue time, and recipient state. Each failure cause has its
    /// own `KeyGrantValidationError`. This method does not verify encrypted material or remote authorization.
    public func validate(
        epoch: SpaceKeyEpoch, recipient: KeyRecipientRecord, accessRevision: AccessRevision, at instant: Date
    ) throws {
        guard accessRevision.spaceID == metadata.spaceID else { throw DomainValidationError.scopeMismatch }
        switch (terms.recipient, recipient) {
        case (.device(let reference), .device(let device)): try requireDevice(device, reference, accessRevision)
        case (.member(let reference), .member(let member, let roleGrant)):
            try requireMember(member, roleGrant, reference, accessRevision)
        default: throw DomainValidationError.missingReference("key recipient")
        }
        try requireEpoch(epoch)
        guard terms.validity.issuedAt >= epoch.metadata.createdAt - Self.issueTimeTolerance else {
            throw KeyGrantValidationError.issuedBeforeEpoch
        }
        guard terms.accessRevision == accessRevision else { throw KeyGrantValidationError.staleAccessRevision }
        guard metadata.state == .active else { throw KeyGrantValidationError.grantInactive }
        try terms.validity.requireValid(at: instant)
    }

    private func requireDevice(
        _ device: DeviceAuthorization, _ reference: ScopedReference<DeviceAuthorization>,
        _ accessRevision: AccessRevision
    ) throws {
        guard device.id == reference.id, device.metadata.spaceID == metadata.spaceID else {
            throw DomainValidationError.missingReference("key recipient")
        }
        guard device.metadata.state == .active else { throw KeyGrantValidationError.recipientInactive }
        switch device.accessState {
        case .revoked: throw KeyGrantValidationError.recipientRevoked
        case .suspended: throw KeyGrantValidationError.recipientSuspended
        case .authorized: break
        }
        guard device.accessRevision == accessRevision else { throw KeyGrantValidationError.staleAccessRevision }
    }

    private func requireMember(
        _ member: SpaceMember, _ roleGrant: RoleGrant, _ reference: ScopedReference<SpaceMember>,
        _ accessRevision: AccessRevision
    ) throws {
        guard member.id == reference.id, member.metadata.spaceID == metadata.spaceID else {
            throw DomainValidationError.missingReference("key recipient")
        }
        guard member.metadata.state == .active else { throw KeyGrantValidationError.recipientInactive }
        switch member.membershipState {
        case .revoked: throw KeyGrantValidationError.recipientRevoked
        case .suspended: throw KeyGrantValidationError.recipientSuspended
        case .active: break
        }
        guard roleGrant.policy.member.id == member.id else {
            throw DomainValidationError.missingReference("key recipient")
        }
        try roleGrant.metadata.require(spaceID: metadata.spaceID)
        guard roleGrant.metadata.state == .active else { throw KeyGrantValidationError.recipientInactive }
        guard roleGrant.policy.accessRevision == accessRevision else {
            throw KeyGrantValidationError.staleAccessRevision
        }
    }

    private func requireEpoch(_ epoch: SpaceKeyEpoch) throws {
        guard epoch.id == terms.epoch.id, epoch.metadata.spaceID == metadata.spaceID else {
            throw DomainValidationError.missingReference("key epoch")
        }
        guard epoch.metadata.state == .active else { throw KeyGrantValidationError.epochInactive }
        switch epoch.epochState {
        case .retired: throw KeyGrantValidationError.epochRetired
        case .pending: throw KeyGrantValidationError.epochPending
        case .current: break
        }
    }
}

public struct EnvelopeDescriptor: Hashable, Sendable {
    public let objectID: UUID
    public let revision: Revision
    public let epoch: ScopedReference<SpaceKeyEpoch>
    public let dependencies: Set<UUID>

    public init(
        objectID: UUID, revision: Revision, epoch: ScopedReference<SpaceKeyEpoch>,
        dependencies: Set<UUID> = []
    ) throws {
        guard !dependencies.contains(objectID) else { throw DomainValidationError.invalidValue("self dependency") }
        self.objectID = objectID
        self.revision = revision
        self.epoch = epoch
        self.dependencies = dependencies
    }
}

/// Why a caller checks an envelope against its epoch. A write needs the current epoch. A historical read may use a
/// retired epoch, because old envelopes keep the epoch that sealed them.
public enum EnvelopePurpose: Hashable, Sendable {
    case write, historicalRead
}

public struct EncryptedEnvelope: Hashable, DomainEntity {
    public static let stableTag = "EncryptedEnvelope"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let descriptor: EnvelopeDescriptor
    public let payload: ProtectedPayload

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        descriptor: EnvelopeDescriptor, payload: ProtectedPayload
    ) throws {
        try descriptor.epoch.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.descriptor = descriptor
        self.payload = payload
    }

    public func require(epoch: SpaceKeyEpoch, purpose: EnvelopePurpose) throws {
        try epoch.metadata.require(spaceID: metadata.spaceID)
        guard epoch.id == descriptor.epoch.id else { throw DomainValidationError.conflict }
        guard epoch.metadata.state == .active else { throw KeyGrantValidationError.epochInactive }
        guard purpose == .write else { return }
        switch epoch.epochState {
        case .retired: throw KeyGrantValidationError.epochRetired
        case .pending: throw KeyGrantValidationError.epochPending
        case .current: break
        }
    }
}

public struct RecoveryDescriptor: Hashable, DomainEntity {
    public static let stableTag = "RecoveryDescriptor"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let epoch: ScopedReference<SpaceKeyEpoch>
    public let protectedMaterial: ProtectedPayload

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        epoch: ScopedReference<SpaceKeyEpoch>, protectedMaterial: ProtectedPayload
    ) throws {
        try epoch.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.epoch = epoch
        self.protectedMaterial = protectedMaterial
    }
}

public struct ReplicaCheckpoint: Hashable, DomainEntity {
    public static let stableTag = "ReplicaCheckpoint"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let device: ScopedReference<DeviceAuthorization>
    public let acceptedRevision: Revision
    public let pendingObjects: Set<UUID>

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, device: ScopedReference<DeviceAuthorization>,
        acceptedRevision: Revision, pendingObjects: Set<UUID> = []
    ) throws {
        try device.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.device = device
        self.acceptedRevision = acceptedRevision
        self.pendingObjects = pendingObjects
    }
}

public struct SyncConflict: Hashable, DomainEntity {
    public static let stableTag = "SyncConflict"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let objectID: UUID
    public let revisions: Set<Revision>

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, objectID: UUID,
        revisions: Set<Revision>
    ) throws {
        guard revisions.count >= 2 else { throw DomainValidationError.invalidValue("conflict revisions") }
        self.id = id
        self.metadata = metadata
        self.objectID = objectID
        self.revisions = revisions
    }
}
