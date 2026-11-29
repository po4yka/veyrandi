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
    case tags(Set<ScopedReference<Tag>>)
    case account(ScopedReference<AccountUnit>)
}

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
