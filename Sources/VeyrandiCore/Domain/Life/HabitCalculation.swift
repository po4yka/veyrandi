public struct HabitHistory: Hashable, Sendable {
    public let period: FinancialDateRange
    public let occurrences: [HabitOccurrence]
    public init(period: FinancialDateRange, occurrences: [HabitOccurrence]) {
        self.period = period; self.occurrences = occurrences
    }
}
public struct HabitSchedule: Hashable, Sendable {
    public let rule: RecurrenceRule
    public let terms: [AnchoredRecurrenceTerms]
    public init(rule: RecurrenceRule, terms: [AnchoredRecurrenceTerms]) { self.rule = rule; self.terms = terms }
}
public struct HabitCalculationRead: Hashable, Sendable {
    public let source: FinancialLedgerRead
    public let rule: HabitRule
    public let schedule: HabitSchedule
    public let history: HabitHistory
    public init(source: FinancialLedgerRead, rule: HabitRule, schedule: HabitSchedule, history: HabitHistory) {
        self.source = source; self.rule = rule; self.schedule = schedule; self.history = history
    }
}
public struct HabitAvoidedAmount: Hashable, Sendable {
    public let slot: FinancialDate
    public let amount: Money
}

public struct HabitSummary: Hashable, Sendable {
    public let read: HabitCalculationRead
    public let estimatedAvoidedCost: ExactQuantity
    public let avoided: Int
    public let consumed: Int
    public let unknown: Int
    public let upcoming: Int
    public let longestAvoidedStreak: Int
    public let currentAvoidedStreak: Int
    public let slots: [FinancialDate]
    public let avoidedAmounts: [HabitAvoidedAmount]
}
