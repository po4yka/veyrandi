public import Foundation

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
        try amount?.requireEntryPrecision()
        if let quoteExpiresAt {
            try IntegrationValidation.requireFinite(quoteExpiresAt, field: "provider quote expiry")
            guard kind == .exchange else { throw DomainValidationError.invalidValue("provider quote expiry") }
        }
        switch kind {
        case .payment, .transfer, .exchange:
            guard amount != nil else { throw DomainValidationError.missingReference("provider action amount") }
            guard sourceAccount != nil else {
                throw DomainValidationError.missingReference("provider action source account")
            }
        case .cardControl, .cancellation:
            guard amount == nil else { throw DomainValidationError.invalidValue("provider action amount") }
        case .mandate, .dispute:
            break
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
    public static let stableTag = "ActionIntent"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let requestID: UUID
    public let terms: ProviderActionTerms

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        requestID: UUID = UUID(), terms: ProviderActionTerms
    ) throws {
        try terms.sourceAccount?.require(spaceID: metadata.spaceID)
        if let quoteExpiresAt = terms.quoteExpiresAt, quoteExpiresAt <= metadata.createdAt {
            throw DomainValidationError.invalidValue("provider quote expiry")
        }
        self.id = id
        self.metadata = metadata
        self.requestID = requestID
        self.terms = terms
    }

    /// Check that a quote exists and is still valid at the instant. A quote ends at its expiry.
    public func requireQuoteValid(at instant: Date) throws {
        try IntegrationValidation.requireFinite(instant, field: "quote check instant")
        guard let quoteExpiresAt = terms.quoteExpiresAt else {
            throw DomainValidationError.missingReference("provider quote")
        }
        if instant >= quoteExpiresAt { throw DomainValidationError.expired }
    }
}

public struct AuthorizationResult: Hashable, DomainEntity {
    public static let stableTag = "AuthorizationResult"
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
        let reference = try providerReference.map {
            try IntegrationValidation.requireNonblank($0, field: "provider action reference", maximumLength: 4096)
        }
        switch state {
        case .draft:
            throw DomainValidationError.invalidState("draft authorization result")
        case .confirmed, .pending:
            guard reference != nil else { throw DomainValidationError.missingReference("provider action reference") }
        case .handedOff, .failed, .cancelled, .unknown:
            break
        }
        self.id = id
        self.metadata = metadata
        self.intent = intent
        self.state = state
        self.providerReference = reference
    }
}

public struct ActionOutcomeEvidence: Hashable, DomainEntity {
    public static let stableTag = "ActionOutcomeEvidence"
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
        if acceptedEvent != nil, evidence == nil { throw DomainValidationError.missingReference("source evidence") }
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
        guard result.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidState("trashed authorization result")
        }
        guard acceptedEvent == nil || result.state == .confirmed else {
            throw DomainValidationError.invalidState("unconfirmed provider outcome")
        }
    }
}
