public import VeyrandiCore

public struct NativeOverviewDay: Hashable, Sendable {
    public let date: FinancialDate
    public let income: ExactQuantity
    public let expense: ExactQuantity
    public let netSpending: ExactQuantity
    public let eventIDs: [EntityID<LedgerEvent>]
    public let canSelect: Bool
    public let complete: Bool
    public let expenseEstimated: Bool
    public let incomeEstimated: Bool
    public let holdsImported: Bool
    public let life: NativeLifeTimeReportParts
}

public struct NativeOverviewCategory: Hashable, Sendable {
    public let categoryID: EntityID<VeyrandiCore.Category>?
    public let isOther: Bool
    public let name: String?
    public let amount: ExactQuantity
    public let share: ExactRational?
    public let percent: ExactDecimal?
    public let compactPercent: ExactDecimal?
    public let eventIDs: [EntityID<LedgerEvent>]
    public let complete: Bool
    public let isEstimated: Bool
    public var icon: CategoryIcon?
    public var color: CategoryColor?
}

public struct NativeSpendingEstimates: Hashable, Sendable {
    public let previous: Bool
    public let current: Bool
    public var change: Bool { previous || current }

    public init(previous: Bool, current: Bool) {
        self.previous = previous
        self.current = current
    }
}

public struct NativeOverviewWeek: Hashable, Sendable {
    public let period: FinancialDateRange
    public let comparisonPeriod: FinancialDateRange
    public let total: ExactQuantity?
    public let previousTotal: ExactQuantity?
    public let change: ExactQuantity?
    public let days: [NativeOverviewDay]
    public let categories: [NativeOverviewCategory]
    public let estimates: NativeSpendingEstimates
    public let life: NativeLifeTimeReportParts
    public let previousLife: NativeLifeTimeReportParts
}

public struct NativeOverviewUpcoming: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case subscription, planned, recorded }
    public let id: String
    public let date: FinancialDate
    public let title: String
    public let amount: Money?
    public let kind: Kind
    public let subscriptionID: EntityID<Subscription>?
    public let eventID: EntityID<LedgerEvent>?
    public let recordPurpose: ComponentPurpose?
    public let isEstimated: Bool
    public let identity: NativeEntityIdentity
}

public struct NativeOverviewGoal: Hashable, Sendable {
    public let goalID: EntityID<SavingsGoal>
    public let name: String
    public let progress: GoalProgress.Result
    public let compactPercent: ExactDecimal?
    public let isEstimated: Bool
}

public struct NativeOverviewBudget: Hashable, Sendable {
    public let id: EntityID<Budget>
    public let name: String
    public let evaluation: NativeBudgetEvaluation
}

public struct NativeOverviewSnapshot: Hashable, Sendable {
    public let query: NativeOverviewQuery
    public let basis: CalculationReadBasis
    public let report: FinancialCalculationResult<FinancialReport>
    public let incomeUsesConversion: Bool
    public let expenseUsesConversion: Bool
    public var reportUsesConversion: Bool { incomeUsesConversion || expenseUsesConversion }
    public let days: [NativeOverviewDay]
    public let categories: [NativeOverviewCategory]
    public let week: NativeOverviewWeek
    public let capital: NativeOverviewCapital
    public let upcoming: [NativeOverviewUpcoming]
    public let firstGoal: NativeOverviewGoal?
    public let budgets: [NativeOverviewBudget]
    public let gaps: [String]
    public internal(set) var month: NativeOverviewMonthChange?
    public internal(set) var left: NativeOverviewLeft?
}

extension NativeOverviewSnapshot {
    public var hasMissingValues: Bool {
        !capital.missing.isEmpty || !reportGaps.isEmpty || firstGoal?.progress.gaps.isEmpty == false
    }

    public var reportGaps: [String] {
        report.gaps.filter { $0 != "report-future-period" }
    }
}
