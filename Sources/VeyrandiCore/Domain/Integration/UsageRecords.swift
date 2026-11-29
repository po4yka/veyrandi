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

    public func validate(run analysis: AnalysisRun) throws {
        guard run.id == analysis.id, run.spaceID == analysis.metadata.spaceID else {
            throw DomainValidationError.missingReference("analysis run")
        }
        guard funding == analysis.request.funding else { throw DomainValidationError.invalidValue("usage funding") }
    }
}
