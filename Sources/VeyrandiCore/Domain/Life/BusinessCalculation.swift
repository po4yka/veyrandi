public enum BusinessTaxBase: Hashable, Sendable { case income, positiveProfit, manual(ExactQuantity) }
public struct BusinessTaxChoice: Hashable, Sendable {
    public let rule: ManualTaxRule
    public let base: BusinessTaxBase
    public init(rule: ManualTaxRule, base: BusinessTaxBase) { self.rule = rule; self.base = base }
}
public struct BusinessCalculationRead: Hashable, Sendable {
    public let source: FinancialLedgerRead
    public let period: FinancialDateRange
    public let allocations: [BusinessAllocation]
    public let taxes: [BusinessTaxChoice]
    public init(
        source: FinancialLedgerRead, period: FinancialDateRange,
        allocations: [BusinessAllocation], taxes: [BusinessTaxChoice] = []
    ) {
        self.source = source; self.period = period; self.allocations = allocations; self.taxes = taxes
    }
}
public struct BusinessSummary: Hashable, Sendable {
    public let read: BusinessCalculationRead
    public let income: ExactQuantity
    public let expenses: ExactQuantity
    public let reimbursements: ExactQuantity
    public let assets: ExactQuantity
    public let profit: ExactQuantity
    public let estimatedTax: ExactQuantity
    public let afterTax: ExactQuantity
}
