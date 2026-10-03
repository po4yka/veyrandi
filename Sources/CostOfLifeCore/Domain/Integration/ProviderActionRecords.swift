import Foundation

public enum ProviderActionKind: Hashable, Sendable {
    case payment, transfer, exchange, mandate, cardControl, dispute, cancellation
}

public enum ExternalActionState: Hashable, Sendable {
    case draft, handedOff, pending, confirmed, failed, cancelled, unknown
}

public struct ProviderActionTerms: Hashable, Sendable {
    public let kind: ProviderActionKind
    public let provider: EntityID<ProviderProfile>
    public let sourceAccount: ScopedReference<Account>?
    public let amount: Money?
    public let quoteExpiresAt: Date?

    public init(
        kind: ProviderActionKind, provider: EntityID<ProviderProfile>,
        sourceAccount: ScopedReference<Account>? = nil, amount: Money? = nil,
        quoteExpiresAt: Date? = nil
    ) throws {
        try amount?.requirePositive()
        if let quoteExpiresAt {
            try IntegrationValidation.requireFinite(quoteExpiresAt, field: "provider quote expiry")
        }
        self.kind = kind
        self.provider = provider
        self.sourceAccount = sourceAccount
        self.amount = amount
        self.quoteExpiresAt = quoteExpiresAt
    }
}

/// An inspectable external request. Creating it performs no provider operation.
public struct ActionIntent: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let requestID: UUID
    public let terms: ProviderActionTerms

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        requestID: UUID = UUID(), terms: ProviderActionTerms
    ) throws {
        try terms.sourceAccount?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.requestID = requestID
        self.terms = terms
    }
}

public struct AuthorizationResult: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let intent: ScopedReference<ActionIntent>
    public let state: ExternalActionState
    public let providerReference: String?

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, intent: ScopedReference<ActionIntent>,
        state: ExternalActionState, providerReference: String? = nil
    ) throws {
        try intent.require(spaceID: metadata.spaceID)
        guard providerReference.map({ !$0.isEmpty }) ?? true else {
            throw DomainValidationError.invalidValue("provider action reference")
        }
        self.id = id
        self.metadata = metadata
        self.intent = intent
        self.state = state
        self.providerReference = providerReference
    }
}

public struct ActionOutcomeEvidence: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let authorization: ScopedReference<AuthorizationResult>
    public let evidence: ScopedReference<SourceEvidence>?
    public let acceptedEvent: ScopedReference<LedgerEvent>?

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        authorization: ScopedReference<AuthorizationResult>, evidence: ScopedReference<SourceEvidence>? = nil,
        acceptedEvent: ScopedReference<LedgerEvent>? = nil
    ) throws {
        try authorization.require(spaceID: metadata.spaceID)
        try evidence?.require(spaceID: metadata.spaceID)
        try acceptedEvent?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.authorization = authorization
        self.evidence = evidence
        self.acceptedEvent = acceptedEvent
    }

    public func validate(authorization result: AuthorizationResult) throws {
        try result.metadata.require(spaceID: metadata.spaceID)
        guard result.id == authorization.id else {
            throw DomainValidationError.missingReference("authorization result")
        }
        guard acceptedEvent == nil || result.state == .confirmed else {
            throw DomainValidationError.invalidState("unconfirmed provider outcome")
        }
    }
}
