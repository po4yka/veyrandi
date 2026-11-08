public import Foundation

public struct AIConversation: Hashable, DomainEntity {
    public static let stableTag = "AIConversation"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let profile: EntityID<AIProfile>
    public let consent: EntityID<ConsentScope>

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        profile: EntityID<AIProfile>, consent: EntityID<ConsentScope>
    ) {
        self.id = id
        self.metadata = metadata
        self.profile = profile
        self.consent = consent
    }
}

public enum AnalysisRunState: Hashable, Sendable {
    case preparing, authorized, generating, provisional, validated, refused, failed, cancelled, unknown
}

public struct AnalysisRun: Hashable, DomainEntity {
    public static let stableTag = "AnalysisRun"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let conversation: ScopedReference<AIConversation>
    public let request: AnalysisRequest
    public let runState: AnalysisRunState

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, conversation: ScopedReference<AIConversation>,
        request: AnalysisRequest, runState: AnalysisRunState = .preparing
    ) throws {
        try conversation.require(spaceID: metadata.spaceID)
        guard request.scope.spaces.contains(metadata.spaceID) else { throw DomainValidationError.scopeMismatch }
        self.id = id
        self.metadata = metadata
        self.conversation = conversation
        self.request = request
        self.runState = runState
    }

    /// The single authorization gate for a run. The caller supplies the principal it authenticated.
    public func validate(
        _ records: RunAuthorizationRecords, principal: EntityID<LocalIdentity>, at instant: Date
    ) throws {
        try requireOpen(conversation: records.conversation)
        guard records.conversation.id == conversation.id else {
            throw DomainValidationError.missingReference("conversation")
        }
        guard records.conversation.consent == records.consent.id else {
            throw DomainValidationError.missingReference("conversation consent")
        }
        guard records.consent.owner == principal else { throw DomainValidationError.invalidValue("consent owner") }
        try requireRoute(records, principal: principal)
        try records.consent.requireAuthorized(request, at: instant)
    }

    private func requireOpen(conversation: AIConversation) throws {
        try conversation.metadata.require(spaceID: metadata.spaceID)
        guard metadata.state == .active else { throw DomainValidationError.invalidState("inactive run") }
        guard conversation.metadata.state == .active else {
            throw DomainValidationError.invalidState("inactive conversation")
        }
        switch runState {
        case .preparing, .authorized, .generating, .provisional: break
        case .validated, .refused, .failed, .cancelled, .unknown:
            throw DomainValidationError.invalidState("run state")
        }
    }

    private func requireRoute(_ records: RunAuthorizationRecords, principal: EntityID<LocalIdentity>) throws {
        let (profile, provider) = (records.profile, records.provider)
        guard profile.id == records.conversation.profile else {
            throw DomainValidationError.missingReference("ai profile")
        }
        guard provider.id == profile.provider else { throw DomainValidationError.missingReference("provider profile") }
        guard profile.funding == request.funding else { throw DomainValidationError.invalidValue("profile funding") }
        if let credential = provider.credential, credential.owner != principal {
            throw DomainValidationError.invalidValue("credential owner")
        }
        if provider.route != .local, !request.recipients.contains(provider.serviceID) {
            throw DomainValidationError.invalidValue("provider recipient")
        }
    }
}

/// The records a caller loads to authorize one run.
public struct RunAuthorizationRecords: Hashable, Sendable {
    public let consent: ConsentScope
    public let conversation: AIConversation
    public let profile: AIProfile
    public let provider: ProviderProfile

    public init(consent: ConsentScope, conversation: AIConversation, profile: AIProfile, provider: ProviderProfile) {
        self.consent = consent
        self.conversation = conversation
        self.profile = profile
        self.provider = provider
    }
}

public struct SnapshotReference: Hashable, Sendable {
    public let snapshot: ScopedReference<CalculationSnapshot>
    public let revision: Revision
    /// Every domain that the resolved snapshot disclosed to the provider.
    public let domains: Set<FinancialDomain>

    public init(
        snapshot: ScopedReference<CalculationSnapshot>, revision: Revision, domains: Set<FinancialDomain>
    ) throws {
        guard !domains.isEmpty else { throw DomainValidationError.invalidValue("snapshot domains") }
        self.snapshot = snapshot
        self.revision = revision
        self.domains = domains
    }
}

public struct ContextManifest: Hashable, DomainEntity {
    public static let stableTag = "ContextManifest"
    public let id: EntityID<Self>
    public let run: ScopedReference<AnalysisRun>
    public let cutoff: Date
    public let inputs: [SnapshotReference]
    public let omittedDomains: Set<FinancialDomain>

    public init(
        id: EntityID<Self> = .init(), run: ScopedReference<AnalysisRun>, cutoff: Date,
        inputs: [SnapshotReference], omittedDomains: Set<FinancialDomain> = []
    ) throws {
        try IntegrationValidation.requireFinite(cutoff, field: "context cutoff")
        guard Set(inputs.map { $0.snapshot }).count == inputs.count else {
            throw DomainValidationError.duplicateIdentity
        }
        guard inputs.allSatisfy({ $0.domains.isDisjoint(with: omittedDomains) }) else {
            throw DomainValidationError.scopeMismatch
        }
        self.id = id
        self.run = run
        self.cutoff = cutoff
        self.inputs = inputs
        self.omittedDomains = omittedDomains
    }

    public func validate(run analysis: AnalysisRun, resolvedInputs: [ResolvedContextInput]) throws {
        guard run.id == analysis.id, run.spaceID == analysis.metadata.spaceID else {
            throw DomainValidationError.missingReference("analysis run")
        }
        guard analysis.metadata.state == .active else { throw DomainValidationError.invalidState("inactive run") }
        guard resolvedInputs.count == inputs.count else {
            throw DomainValidationError.missingReference("context inputs")
        }
        guard Set(resolvedInputs.map { $0.snapshot.id }).count == resolvedInputs.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let resolvedBySnapshot = Dictionary(
            uniqueKeysWithValues: resolvedInputs.map {
                (ScopedReference<CalculationSnapshot>(spaceID: $0.snapshot.metadata.spaceID, id: $0.snapshot.id), $0)
            })
        for input in inputs {
            guard let resolved = resolvedBySnapshot[input.snapshot] else {
                throw DomainValidationError.missingReference("context snapshot")
            }
            try require(input, resolved: resolved, in: analysis.request.scope)
        }
        guard omittedDomains.isSubset(of: analysis.request.scope.domains) else {
            throw DomainValidationError.scopeMismatch
        }
        let covered = inputs.reduce(into: omittedDomains) { $0.formUnion($1.domains) }
        guard analysis.request.scope.domains.isSubset(of: covered) else {
            throw DomainValidationError.missingReference("context domain")
        }
    }

    /// The latest financial day that `cutoff` can denote in any time zone: the UTC calendar day plus one day.
    /// The run carries no time zone, so this rejects only a snapshot that no zone could place before the cutoff.
    private var latestFinancialCutoff: FinancialDate {
        get throws {
            let unixEpoch = try FinancialDate(year: 1970, month: 1, day: 1)
            let utcDays = Int((cutoff.timeIntervalSince1970 / 86_400).rounded(.down))
            return try GregorianDay.date(at: GregorianDay.index(unixEpoch) + utcDays + 1)
        }
    }

    private func require(_ input: SnapshotReference, resolved: ResolvedContextInput, in scope: AnalysisScope) throws {
        guard resolved.snapshot.metadata.revision == input.revision else { throw DomainValidationError.conflict }
        guard resolved.snapshot.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidState("trashed context snapshot")
        }
        guard resolved.snapshot.definition.calculatedAt <= cutoff else {
            throw DomainValidationError.invalidState("context cutoff")
        }
        guard try resolved.snapshot.basis.query.dates.cutoff <= latestFinancialCutoff else {
            throw DomainValidationError.invalidState("context financial cutoff")
        }
        guard resolved.disclosure.isContained(in: scope), resolved.disclosure.domains == input.domains,
            resolved.disclosure.domains.isDisjoint(with: omittedDomains)
        else { throw DomainValidationError.scopeMismatch }
    }
}

public enum ProposalTarget: Hashable, Sendable {
    case event(ScopedReference<LedgerEvent>)
    case budget(ScopedReference<Budget>)
    case plan(ScopedReference<PlannedSpending>)
    case funding(ScopedReference<FundingTarget>)
    case recurrence(ScopedReference<RecurrenceRule>)
    case category(ScopedReference<Category>)

    public func require(spaceID: SpaceID) throws {
        switch self {
        case .event(let target): try target.require(spaceID: spaceID)
        case .budget(let target): try target.require(spaceID: spaceID)
        case .plan(let target): try target.require(spaceID: spaceID)
        case .funding(let target): try target.require(spaceID: spaceID)
        case .recurrence(let target): try target.require(spaceID: spaceID)
        case .category(let target): try target.require(spaceID: spaceID)
        }
    }

    /// The domains in which the target lives. A run needs at least one of them in its scope.
    var domains: Set<FinancialDomain> {
        switch self {
        case .event, .category: [.activity]
        case .budget: [.budgets]
        case .plan: [.plans]
        case .funding: [.goals, .plans]
        case .recurrence: [.subscriptions, .obligations]
        }
    }

    func accepts(_ change: ProposedChange) -> Bool {
        switch (self, change) {
        case (_, .note): true
        case (.event, .amount), (.budget, .amount), (.plan, .amount), (.recurrence, .amount): true
        case (.event, .date), (.plan, .date), (.recurrence, .date): true
        case (.event, .classification), (.event, .tags), (.event, .account): true
        case (.funding, .funding): true
        default: false
        }
    }
}

public enum ProposedChange: Hashable, Sendable {
    /// Every reference of the change lives in this space, and a tag change names at least one tag.
    func require(spaceID: SpaceID) throws {
        switch self {
        case .classification(let category): try category?.require(spaceID: spaceID)
        case .tags(let tags):
            guard !tags.isEmpty else { throw DomainValidationError.invalidValue("proposal tags") }
            for tag in tags { try tag.require(spaceID: spaceID) }
        case .account(let unit): try unit.require(spaceID: spaceID)
        case .amount, .note, .date, .funding: break
        }
    }

    case amount(Money), note(String), date(FinancialDate)
    case classification(ScopedReference<Category>?), funding(Money)
    /// These tags join the record's tags.
    case tags(Set<ScopedReference<Tag>>)
    /// The record moves to this account unit.
    case account(ScopedReference<AccountUnit>)
}

/// A versioned draft only. There is no execution or confirmation method.
public struct AnalysisProposal: Hashable, DomainEntity {
    public static let stableTag = "AnalysisProposal"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let run: ScopedReference<AnalysisRun>
    public let target: ProposalTarget
    public let terms: ProposalTerms

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, run: ScopedReference<AnalysisRun>,
        target: ProposalTarget, terms: ProposalTerms
    ) throws {
        try run.require(spaceID: metadata.spaceID)
        try target.require(spaceID: metadata.spaceID)
        for evidence in terms.evidence { try evidence.require(spaceID: metadata.spaceID) }
        for record in terms.sourceRecords { try record.require(spaceID: metadata.spaceID) }
        try terms.change.require(spaceID: metadata.spaceID)
        guard target.accepts(terms.change) else { throw DomainValidationError.invalidValue("proposal change") }
        guard !terms.evidence.isEmpty || !terms.sourceRecords.isEmpty else {
            throw DomainValidationError.missingReference("proposal evidence")
        }
        guard Set(terms.evidence).count == terms.evidence.count else { throw DomainValidationError.duplicateIdentity }
        self.id = id
        self.metadata = metadata
        self.run = run
        self.target = target
        self.terms = terms
    }

    /// A proposal is a draft only for an active, validated run whose scope covers the target.
    public func validate(run analysis: AnalysisRun) throws {
        guard run.id == analysis.id, run.spaceID == analysis.metadata.spaceID,
            run.spaceID == metadata.spaceID
        else { throw DomainValidationError.missingReference("analysis run") }
        guard analysis.metadata.state == .active else { throw DomainValidationError.invalidState("inactive run") }
        guard analysis.runState == .validated else { throw DomainValidationError.invalidState("run state") }
        guard !target.domains.isDisjoint(with: analysis.request.scope.domains) else {
            throw DomainValidationError.scopeMismatch
        }
    }
}

public struct ProposalTerms: Hashable, Sendable {
    public let expectedRevision: Revision
    public let change: ProposedChange
    public let evidence: [ScopedReference<SourceEvidence>]
    /// The ledger records that support the change, when no external evidence does.
    public let sourceRecords: [ScopedReference<LedgerEvent>]

    public init(
        expectedRevision: Revision, change: ProposedChange, evidence: [ScopedReference<SourceEvidence>] = [],
        sourceRecords: [ScopedReference<LedgerEvent>] = []
    ) {
        self.expectedRevision = expectedRevision
        self.change = change
        self.evidence = evidence
        self.sourceRecords = sourceRecords
    }
}

public struct UsageAmounts: Hashable, Sendable {
    public let inputTokens: Int
    public let outputTokens: Int
    public let estimatedCost: Money?
    public let reportedCost: Money?
    public let settledCost: Money?

    public init(
        inputTokens: Int, outputTokens: Int, estimatedCost: Money? = nil,
        reportedCost: Money? = nil, settledCost: Money? = nil
    ) throws {
        guard inputTokens >= 0, outputTokens >= 0 else { throw DomainValidationError.invalidValue("token usage") }
        for cost in [estimatedCost, reportedCost, settledCost].compactMap({ $0 }) {
            guard !cost.amount.isNegative else { throw DomainValidationError.invalidValue("negative usage cost") }
        }
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.estimatedCost = estimatedCost
        self.reportedCost = reportedCost
        self.settledCost = settledCost
    }
}

public struct UsageRecord: Hashable, DomainEntity {
    public static let stableTag = "UsageRecord"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let run: ScopedReference<AnalysisRun>
    public let funding: ServicePayer
    public let amounts: UsageAmounts

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, run: ScopedReference<AnalysisRun>,
        funding: ServicePayer, amounts: UsageAmounts
    ) throws {
        try run.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.run = run
        self.funding = funding
        self.amounts = amounts
    }

    /// Usage is billed to the payer that the run authorized.
    public func validate(run analysis: AnalysisRun) throws {
        guard run.id == analysis.id, run.spaceID == analysis.metadata.spaceID else {
            throw DomainValidationError.missingReference("analysis run")
        }
        guard funding == analysis.request.funding else { throw DomainValidationError.invalidValue("usage funding") }
    }
}
