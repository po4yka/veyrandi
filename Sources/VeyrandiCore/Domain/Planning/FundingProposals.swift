public struct FundingRequest: Hashable, Sendable {
    public let target: ScopedReference<FundingTarget>
    public let money: Money
    public let source: FundingSource
    public let allowPartial: Bool
    public let order: Int
    public let protected: Bool

    public init(
        target: ScopedReference<FundingTarget>, money: Money, source: FundingSource = .pool,
        allowPartial: Bool = false, order: Int = 0, protected: Bool = false
    ) throws {
        try money.requirePositive()
        try money.requireEntryPrecision()
        self.target = target
        self.money = money
        self.source = source
        self.allowPartial = allowPartial
        self.order = order
        self.protected = protected
    }
}

public struct FundingProposal: Hashable, Sendable {
    public let request: FundingRequest
    public let suggested: Money
    public let shortage: Money
    public let assignment: FundingAssignment?
}

public struct FundingPlan: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let proposals: [FundingProposal]
}

extension FundingEngine {
    public static func propose(
        run: FundingRun, requests: [FundingRequest], currentReadBasis: CalculationReadBasis,
        minimumPoolReserve: Money? = nil
    ) throws -> FundingPlan {
        try run.requireCurrent(currentReadBasis)
        guard run.isComplete || (!requests.isEmpty && run.lacksOnlyRates(outside: Set(requests.map(\.money.currency))))
        else { throw DomainValidationError.invalidState("incomplete funding backing") }
        try DomainValidation.unique(requests.map(\.target))
        var state = try FundingProposalState(run: run, reserve: minimumPoolReserve)
        let ordered = try state.ordered(requests)
        let proposals = try ordered.map { try state.proposal($0) }
        return FundingPlan(basis: run.read.basis, proposals: proposals)
    }
}
