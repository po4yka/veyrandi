public import Foundation
public import VeyrandiCore

/// Explicit inputs make a dashboard repeatable and independent of the device clock.
public struct NativeOverviewQuery: Hashable, Sendable {
    public let period: FinancialDateRange
    public let today: FinancialDate
    public let firstWeekday: Int
    public let reportingCurrency: Currency
    public let rates: [ExchangeRateBasis]
    public let valuationInstant: Date
    /// The zone that maps a financial day to instants, such as the end of a past month for quote freshness.
    public let timeZone: TimeZone

    public init(
        period: FinancialDateRange, today: FinancialDate, firstWeekday: Int = 1,
        reportingCurrency: Currency, rates: [ExchangeRateBasis] = [], valuationInstant: Date, timeZone: TimeZone
    ) throws {
        guard (1...7).contains(firstWeekday), period.start.days(to: period.end) < 366,
            valuationInstant.timeIntervalSinceReferenceDate.isFinite
        else { throw DomainValidationError.invalidValue("overview query") }
        self.period = period; self.today = today; self.firstWeekday = firstWeekday
        self.reportingCurrency = reportingCurrency; self.rates = rates; self.valuationInstant = valuationInstant
        self.timeZone = timeZone
    }
}

public struct NativeOverviewDay: Hashable, Sendable {
    public let date: FinancialDate
    public let income: ExactQuantity
    public let expense: ExactQuantity
    public let netSpending: ExactQuantity
    public let eventIDs: [EntityID<LedgerEvent>]
    public let canSelect: Bool
    public let complete: Bool
    public let isEstimated: Bool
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
    /// The stored icon of the category; `nil` for Uncategorized and Other.
    public var icon: CategoryIcon?
    /// The stored color of the category; `nil` for Uncategorized and Other.
    public var color: CategoryColor?
}

public struct NativeOverviewWeek: Hashable, Sendable {
    public let period: FinancialDateRange
    public let comparisonPeriod: FinancialDateRange
    public let total: ExactQuantity?
    public let previousTotal: ExactQuantity?
    public let change: ExactQuantity?
    public let days: [NativeOverviewDay]
    public let categories: [NativeOverviewCategory]
    public let isEstimated: Bool
}

public struct NativeOverviewUpcoming: Hashable, Sendable {
    /// `planned` is an open payment of a repeating rule, which has no record yet.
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
    public let reportUsesConversion: Bool
    public let days: [NativeOverviewDay]
    public let categories: [NativeOverviewCategory]
    public let week: NativeOverviewWeek
    public let capital: NativeOverviewCapital
    public let upcoming: [NativeOverviewUpcoming]
    public let firstGoal: NativeOverviewGoal?
    public let budgets: [NativeOverviewBudget]
    public let gaps: [String]
}
