public import Foundation

public struct LocalizedLabel: Hashable, Sendable {
    public let english: String
    public let russian: String

    public init(english: String, russian: String) throws {
        self.english = try IntegrationValidation.requireNonblank(english, field: "localized label")
        self.russian = try IntegrationValidation.requireNonblank(russian, field: "localized label")
    }
}

public enum AutomationActionKind: Hashable, Sendable {
    case query, draft, deterministicWrite, reviewedWrite, export, externalHandoff
}

public struct ActionDefinition: Hashable, DomainEntity {
    public static let stableTag = "ActionDefinition"
    public let id: EntityID<Self>
    public let stableID: String
    public let title: LocalizedLabel
    public let kind: AutomationActionKind

    public init(
        id: EntityID<Self> = .init(), stableID: String, title: LocalizedLabel, kind: AutomationActionKind
    ) throws {
        self.id = id
        self.stableID = try IntegrationValidation.requireNonblank(stableID, field: "action identity")
        self.title = title
        self.kind = kind
    }
}

public enum AutomationPostingPolicy: Hashable, Sendable {
    case reviewed, completeDeterministic
}

public struct AutomationProfile: Hashable, DomainEntity {
    public static let stableTag = "AutomationProfile"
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
        guard metadata.state == .active else { throw DomainValidationError.invalidState("inactive automation profile") }
        guard action.id == definition else { throw DomainValidationError.missingReference("action definition") }
        guard postingPolicy == .completeDeterministic else { return }
        switch action.kind {
        case .deterministicWrite: break
        case .reviewedWrite: throw DomainValidationError.invalidState("unattended reviewed write")
        case .query, .draft, .export, .externalHandoff:
            throw DomainValidationError.invalidState("posting policy needs a write action")
        }
    }
}

public struct ActionBinding: Hashable, DomainEntity {
    public static let stableTag = "ActionBinding"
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
    public static let stableTag = "ActionInvocation"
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

    /// The invocation ran against one access revision; any other revision or space makes it stale.
    public func requireCurrent(access: AccessRevision) throws {
        guard access == expectedAccess else { throw DomainValidationError.conflict }
    }
}

public enum ReviewState: Hashable, Sendable {
    case needsReview, approved, invalidated, rejected
}

public struct ReviewCheckpoint: Hashable, DomainEntity {
    public static let stableTag = "ReviewCheckpoint"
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
        guard reviewState != .approved || !expectedVersions.isEmpty else {
            throw DomainValidationError.invalidState("approval without versions")
        }
        self.id = id
        self.metadata = metadata
        self.invocation = invocation
        self.expectedVersions = expectedVersions
        self.reviewState = reviewState
    }

    /// An approval holds only while every record it covered keeps the revision that the reviewer saw.
    public func requireCurrent(_ revisions: [EntityPointer: Revision]) throws {
        guard metadata.state == .active else { throw DomainValidationError.invalidState("inactive review checkpoint") }
        guard reviewState == .approved else { throw DomainValidationError.invalidState("review not approved") }
        for (reference, revision) in expectedVersions where revisions[reference] != revision {
            throw DomainValidationError.conflict
        }
    }
}

public enum AutomationOutcomeState: Hashable, Sendable {
    case draftCreated, saved, empty, blocked, failed, cancelled, deferred, partial, unknown
}

public struct AutomationOutcome: Hashable, DomainEntity {
    public static let stableTag = "AutomationOutcome"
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

    /// The caller loads the invocation and the command result that this outcome references.
    public func validate(invocation resolved: ActionInvocation, command resolvedCommand: CommandResult?) throws {
        guard invocation.spaceID == resolved.metadata.spaceID, invocation.id == resolved.id else {
            throw DomainValidationError.missingReference("invocation")
        }
        guard command?.id == resolvedCommand?.id, command?.spaceID == resolvedCommand?.metadata.spaceID else {
            throw DomainValidationError.missingReference("command result")
        }
        guard let resolvedCommand else { return }
        guard resolvedCommand.identity.operationID == resolved.operationID else { throw DomainValidationError.conflict }
        let isCommitted: Bool
        if case .committed = resolvedCommand.outcome { isCommitted = true } else { isCommitted = false }
        switch state {
        case .saved:
            guard isCommitted else {
                throw DomainValidationError.invalidState("saved automation without committed command")
            }
        case .draftCreated, .empty, .blocked, .cancelled, .deferred:
            guard !isCommitted else {
                throw DomainValidationError.invalidState("committed command without saved outcome")
            }
        case .partial, .failed, .unknown: break
        }
    }
}
