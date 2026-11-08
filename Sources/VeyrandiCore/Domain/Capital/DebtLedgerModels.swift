/// A debt is the revision owner of its effective terms and dated settlements.
/// Accepted actuals are always read from the ledger, never copied into this aggregate.
public struct DebtPlan: Hashable, Sendable {
    public let debt: Debt
    public let opened: FinancialDate
    public let terms: [DebtTerms]
    public let settlements: [DatedDebtSettlement]
    public let fees: [DatedDebtFee]
    public let policy: DebtCalculationPolicy
    public let repayment: DebtRepaymentTerms
    public let payoff: RetainedDebtPayoff?

    public init(
        debt: Debt, opened: FinancialDate, terms: [DebtTerms] = [],
        settlements: [DatedDebtSettlement] = [], fees: [DatedDebtFee] = [], policy: DebtCalculationPolicy,
        repayment: DebtRepaymentTerms = .none, payoff: RetainedDebtPayoff? = nil
    ) throws {
        guard terms.count <= 4096, settlements.count <= 100000, fees.count <= 4096 else {
            throw DomainValidationError.outOfRange("debt records")
        }
        try PlanningValidation.unique(terms.map(\.id))
        try PlanningValidation.unique(settlements.map { $0.settlement.id })
        for term in terms {
            try term.metadata.require(spaceID: debt.metadata.spaceID)
            guard term.debt.id == debt.id else { throw DomainValidationError.missingReference("debt terms owner") }
        }
        for dated in settlements {
            try dated.settlement.metadata.require(spaceID: debt.metadata.spaceID)
            guard dated.settlement.debt.id == debt.id else {
                throw DomainValidationError.missingReference("debt settlement owner")
            }
        }
        self.debt = debt; self.opened = opened; self.terms = terms
        self.settlements = settlements; self.fees = fees; self.policy = policy
        if let minimum = repayment.minimum { try minimum.require(currency: debt.definition.principal.currency) }
        self.repayment = repayment; self.payoff = payoff
        _ = try calculation(events: [])
    }

    /// Later records replay on top of this date, so a change on or before it needs the settlement reversed first.
    public var lastEffectiveSettlementDate: FinancialDate? {
        settlements.filter { $0.settlement.metadata.state.hasFinancialEffect }.map(\.date).max()
    }

    public func calculation(events: [LedgerEvent]) throws -> DebtCalculationInput {
        try .init(
            debt: debt, opened: opened,
            records: .init(terms: terms, settlements: settlements, events: events, fees: fees), policy: policy)
    }
}

public struct LedgerCapitalCatalog: Hashable, Sendable {
    public let debts: [DebtPlan]
    public let assets: [InvestmentAsset]
    public let holdings: [InvestmentHoldingPlan]
    public let noncash: [NoncashPosition]
    /// Retained Capital snapshots, month ends and the ones the person saved.
    public let snapshots: [CapitalSnapshot]
    public init(
        debts: [DebtPlan] = [], assets: [InvestmentAsset] = [], holdings: [InvestmentHoldingPlan] = [],
        noncash: [NoncashPosition] = [], snapshots: [CapitalSnapshot] = []
    ) {
        self.debts = debts; self.assets = assets; self.holdings = holdings; self.noncash = noncash
        self.snapshots = snapshots
    }
}
