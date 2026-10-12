public import Foundation

public enum FinancialDomain: Hashable, Sendable, CaseIterable {
    case accounts, activity, budgets, obligations, subscriptions, goals, plans, debt
    case investments, lifeTools, statistics, attachments
}

public enum ServicePayer: Hashable, Sendable {
    case userAccount(EntityID<LocalIdentity>), application, consumerPlan
}

public struct AnalysisScope: Hashable, Sendable {
    public let spaces: Set<SpaceID>
    public let domains: Set<FinancialDomain>
    public let period: FinancialDateRange?
    public let includesPrivateDocuments: Bool

    public init(
        spaces: Set<SpaceID>, domains: Set<FinancialDomain>, period: FinancialDateRange? = nil,
        includesPrivateDocuments: Bool = false
    ) throws {
        guard !spaces.isEmpty, !domains.isEmpty else {
            throw DomainValidationError.invalidValue("empty analysis scope")
        }
        guard !includesPrivateDocuments || domains.contains(.attachments) else {
            throw DomainValidationError.invalidValue("private documents without attachments")
        }
        self.spaces = spaces
        self.domains = domains
        self.period = period
        self.includesPrivateDocuments = includesPrivateDocuments
    }

    public func isContained(in authorized: Self) -> Bool {
        spaces.isSubset(of: authorized.spaces) && domains.isSubset(of: authorized.domains)
            && (!includesPrivateDocuments || authorized.includesPrivateDocuments)
            && periodIsContained(in: authorized.period)
    }

    private func periodIsContained(in authorizedPeriod: FinancialDateRange?) -> Bool {
        guard let authorizedPeriod else { return true }
        guard let period else { return false }
        return period.start >= authorizedPeriod.start && period.end <= authorizedPeriod.end
    }
}

public struct ConsentTerms: Hashable, Sendable {
    public let scope: AnalysisScope
    public let recipients: Set<String>
    public let funding: ServicePayer
    public let validity: GrantValidity

    public init(
        scope: AnalysisScope, recipients: Set<String>, funding: ServicePayer, validity: GrantValidity
    ) throws {
        self.scope = scope
        self.recipients = Set(
            try recipients.map { try IntegrationValidation.requireNonblank($0, field: "consent recipient") })
        self.funding = funding
        self.validity = validity
    }
}

public struct ConsentScope: Hashable, DomainEntity {
    public static let stableTag = "ConsentScope"
    public let id: EntityID<Self>
    public let owner: EntityID<LocalIdentity>
    public let terms: ConsentTerms
    public let revoked: Bool

    public init(
        id: EntityID<Self> = .init(), owner: EntityID<LocalIdentity>, terms: ConsentTerms, revoked: Bool = false
    ) {
        self.id = id
        self.owner = owner
        self.terms = terms
        self.revoked = revoked
    }

    public func requireAuthorized(_ request: AnalysisRequest, at instant: Date) throws {
        guard !revoked else { throw DomainValidationError.invalidState("consent revoked") }
        try terms.validity.requireValid(at: instant)
        guard request.scope.isContained(in: terms.scope) else { throw DomainValidationError.scopeMismatch }
        guard request.recipients.isSubset(of: terms.recipients) else {
            throw DomainValidationError.invalidValue("unconsented recipient")
        }
        guard request.funding == terms.funding else { throw DomainValidationError.invalidValue("unconsented funding") }
    }
}

public struct AnalysisRequest: Hashable, Sendable {
    public let scope: AnalysisScope
    public let recipients: Set<String>
    public let funding: ServicePayer

    public init(scope: AnalysisScope, recipients: Set<String>, funding: ServicePayer) throws {
        self.scope = scope
        self.recipients = Set(
            try recipients.map { try IntegrationValidation.requireNonblank($0, field: "request recipient") })
        self.funding = funding
    }
}

public struct AIProfile: Hashable, DomainEntity {
    public static let stableTag = "AIProfile"
    public let id: EntityID<Self>
    public let provider: EntityID<ProviderProfile>
    public let modelID: String
    public let funding: ServicePayer

    public init(
        id: EntityID<Self> = .init(), provider: EntityID<ProviderProfile>, modelID: String,
        funding: ServicePayer
    ) throws {
        self.id = id
        self.provider = provider
        self.modelID = try IntegrationValidation.requireNonblank(modelID, field: "model identity")
        self.funding = funding
    }
}

public struct ModelCapability: Hashable, DomainEntity {
    public static let stableTag = "ModelCapability"
    public let profile: EntityID<AIProfile>
    public let supportedLanguages: Set<String>
    public let contextTokenLimit: Int
    public let observedAt: Date
    public let supportsReadTools: Bool

    public init(
        profile: EntityID<AIProfile>, supportedLanguages: Set<String>, contextTokenLimit: Int,
        observedAt: Date, supportsReadTools: Bool
    ) throws {
        guard !supportedLanguages.isEmpty, contextTokenLimit > 0 else {
            throw DomainValidationError.invalidValue("model capability")
        }
        try IntegrationValidation.requireFinite(observedAt, field: "model observation instant")
        self.profile = profile
        self.supportedLanguages = Set(
            try supportedLanguages.map { try IntegrationValidation.requireNonblank($0, field: "model language") })
        self.contextTokenLimit = contextTokenLimit
        self.observedAt = observedAt
        self.supportsReadTools = supportsReadTools
    }
}
