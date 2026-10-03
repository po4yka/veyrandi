import Foundation

public struct LocalizedLabel: Hashable, Sendable {
    public let english: String
    public let russian: String

    public init(english: String, russian: String) throws {
        guard !english.isEmpty, !russian.isEmpty else { throw DomainValidationError.invalidValue("localized label") }
        self.english = english
        self.russian = russian
    }
}

public enum AutomationActionKind: Hashable, Sendable {
    case query, draft, deterministicWrite, reviewedWrite, export, externalHandoff
}

public struct ActionDefinition: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let stableID: String
    public let title: LocalizedLabel
    public let kind: AutomationActionKind

    public init(
        id: EntityID<Self> = .init(), stableID: String, title: LocalizedLabel, kind: AutomationActionKind
    ) throws {
        guard !stableID.isEmpty else { throw DomainValidationError.invalidValue("action identity") }
        self.id = id
        self.stableID = stableID
        self.title = title
        self.kind = kind
    }
}

public enum AutomationPostingPolicy: Hashable, Sendable {
    case reviewed, completeDeterministic
}

public struct AutomationProfile: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let definition: EntityID<ActionDefinition>
    public let postingPolicy: AutomationPostingPolicy
    public let consent: EntityID<ConsentScope>?

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, definition: EntityID<ActionDefinition>,
        postingPolicy: AutomationPostingPolicy = .reviewed, consent: EntityID<ConsentScope>? = nil
    ) {
        self.id = id
        self.metadata = metadata
        self.definition = definition
        self.postingPolicy = postingPolicy
        self.consent = consent
    }

    public func validate(action: ActionDefinition) throws {
        guard action.id == definition else { throw DomainValidationError.missingReference("action definition") }
        if postingPolicy == .completeDeterministic {
            guard action.kind == .deterministicWrite else {
                throw DomainValidationError.invalidState("unattended generated or reviewed write")
            }
        }
    }
}

public struct ActionBinding: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let profile: ScopedReference<AutomationProfile>
    public let references: Set<EntityPointer>

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        profile: ScopedReference<AutomationProfile>, references: Set<EntityPointer>
    ) throws {
        try profile.require(spaceID: metadata.spaceID)
        for reference in references { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.profile = profile
        self.references = references
    }
}

public struct ActionInvocation: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let binding: ScopedReference<ActionBinding>
    public let operationID: UUID
    public let expectedAccess: AccessRevision

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, binding: ScopedReference<ActionBinding>,
        operationID: UUID, expectedAccess: AccessRevision
    ) throws {
        try binding.require(spaceID: metadata.spaceID)
        guard expectedAccess.spaceID == metadata.spaceID else { throw DomainValidationError.scopeMismatch }
        self.id = id
        self.metadata = metadata
        self.binding = binding
        self.operationID = operationID
        self.expectedAccess = expectedAccess
    }
}

public enum ReviewState: Hashable, Sendable {
    case needsReview, approved, invalidated, rejected
}

public struct ReviewCheckpoint: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let invocation: ScopedReference<ActionInvocation>
    public let expectedVersions: [EntityPointer: Revision]
    public let reviewState: ReviewState

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, invocation: ScopedReference<ActionInvocation>,
        expectedVersions: [EntityPointer: Revision], reviewState: ReviewState = .needsReview
    ) throws {
        try invocation.require(spaceID: metadata.spaceID)
        for reference in expectedVersions.keys { try reference.require(spaceID: metadata.spaceID) }
        self.id = id
        self.metadata = metadata
        self.invocation = invocation
        self.expectedVersions = expectedVersions
        self.reviewState = reviewState
    }
}

public enum AutomationOutcomeState: Hashable, Sendable {
    case draftCreated, saved, empty, blocked, failed, cancelled, deferred, partial, unknown
}

public struct AutomationOutcome: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let invocation: ScopedReference<ActionInvocation>
    public let state: AutomationOutcomeState
    public let command: ScopedReference<CommandResult>?

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, invocation: ScopedReference<ActionInvocation>,
        state: AutomationOutcomeState, command: ScopedReference<CommandResult>? = nil
    ) throws {
        try invocation.require(spaceID: metadata.spaceID)
        try command?.require(spaceID: metadata.spaceID)
        guard state != .saved || command != nil else {
            throw DomainValidationError.invalidState("saved automation without command result")
        }
        self.id = id
        self.metadata = metadata
        self.invocation = invocation
        self.state = state
        self.command = command
    }
}
