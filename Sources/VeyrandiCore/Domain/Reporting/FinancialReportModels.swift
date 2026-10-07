public struct FinancialReportSelection: Hashable, Sendable {
    public var categories: Set<ScopedReference<Category>> = []
    public var includeDescendants = true
    public var accounts: Set<ScopedReference<Account>> = []
    public var tags: Set<ScopedReference<Tag>> = []
    public var counterparties: Set<ScopedReference<Counterparty>> = []
    public var contexts: Set<ScopedReference<Context>> = []
    public var purposes: Set<ComponentPurpose> = []
    public var currencies: Set<Currency> = []
    public init() {}
}

public struct FinancialReportQuery: Hashable, Sendable {
    public let period: FinancialDateRange
    public let dateBasis: LedgerDateBasis
    public let selection: FinancialReportSelection
    public init(
        period: FinancialDateRange, dateBasis: LedgerDateBasis = .financial,
        selection: FinancialReportSelection = .init()
    ) {
        self.period = period
        self.dateBasis = dateBasis
        self.selection = selection
    }
}

public struct FinancialReportAssociations: Hashable, Sendable {
    public let tags: [Tag]
    public let tagLinks: [TagLink]
    public let contexts: [Context]
    public let contextLinks: [ContextLink]
    public init(
        tags: [Tag] = [], tagLinks: [TagLink] = [], contexts: [Context] = [], contextLinks: [ContextLink] = []
    ) {
        self.tags = tags; self.tagLinks = tagLinks; self.contexts = contexts; self.contextLinks = contextLinks
    }
}
public struct FinancialReportRead: Hashable, Sendable {
    public let source: FinancialLedgerRead
    public let query: FinancialReportQuery
    public let associations: FinancialReportAssociations
    public var tagLinks: [TagLink] { associations.tagLinks }
    public var contextLinks: [ContextLink] { associations.contextLinks }
    public init(
        source: FinancialLedgerRead, query: FinancialReportQuery,
        associations: FinancialReportAssociations = .init()
    ) {
        self.source = source; self.query = query; self.associations = associations
    }
}

public struct FinancialReportRow: Hashable, Sendable {
    public let event: ScopedReference<LedgerEvent>
    public let component: ScopedReference<EventComponent>
    public let split: ScopedReference<ClassificationSplit>?
    public let date: FinancialDate
    public let category: ScopedReference<Category>?
    public let counterparty: ScopedReference<Counterparty>?
    public let accounts: Set<ScopedReference<Account>>
    public let purpose: ComponentPurpose
    public let original: Money
    public let share: ExactRational
    public let value: ExactQuantity?
    public let cashInflow: ExactQuantity?
    public let cashOutflow: ExactQuantity?
    public var cashFlow: ExactQuantity? {
        get throws {
            guard let cashInflow, let cashOutflow else { return nil }
            return try cashInflow.subtracting(cashOutflow)
        }
    }
    public let income: Bool
    public let expense: Bool
    public let refund: Bool
    var countsInFlowTotals: Bool { income || expense || refund }
}

public struct FinancialReportTotals: Hashable, Sendable {
    public let income: ExactQuantity
    public let expenses: ExactQuantity
    public let refunds: ExactQuantity
    public let netSpending: ExactQuantity
    public let savings: ExactQuantity
    public let savingsRate: ExactRational?
    /// Net spending per elapsed day, from the period start through the earlier of its end and the cutoff.
    /// Nil when the cutoff is before the period start.
    public let averageDailySpending: ExactQuantity?
    public let cashInflow: ExactQuantity
    public let cashOutflow: ExactQuantity
    public let netCashFlow: ExactQuantity
}

public struct FinancialReport: Hashable, Sendable {
    public let read: FinancialReportRead
    public var query: FinancialReportQuery { read.query }
    public let rows: [FinancialReportRow]
    public let totals: FinancialReportTotals
    /// True when every income, expense and refund row has a value and a date. Gaps that touch other rows,
    /// such as a cash rate or a transfer row without a rate, do not clear it.
    public let flowTotalsComplete: Bool
    public var drillDown: Set<ScopedReference<EventComponent>> { Set(rows.map(\.component)) }
}

public struct FinancialPeriodComparison: Hashable, Sendable {
    public let previousContext: FinancialCalculationContext
    public let currentContext: FinancialCalculationContext
    public let previous: FinancialReport
    public let current: FinancialReport
    public let change: ExactQuantity
    public let relativeChange: ExactRational?
    public let sameDuration: Bool
}
