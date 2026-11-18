public import VeyrandiCore

/// The facts of the summary sentence in the main budget block of Planning (DESIGN.md section 4): the spending and
/// the limit of the current period of the first active expense-limit budget, through today, and the days after today.
public struct NativePlanningLead: Hashable, Sendable {
    public let budgetID: EntityID<Budget>
    public let spent: NativeBudgetFigure
    public let limit: NativeBudgetFigure
    public let through: FinancialDate
    /// The days of the period after `through`; zero on its last day.
    public let daysLeft: Int
    /// The limit less the spending; nil when the budget is over.
    public let remaining: NativeBudgetFigure?
    /// The pace chart of the same period, with its planned-aware even-pace line.
    public let pace: NativeBudgetPace

    /// `nil` when no such budget exists, when today is outside its current period, or when its values are incomplete.
    /// The first budget decides: a later budget does not stand in for an incomplete one.
    public static func make(
        read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis] = []
    ) -> Self? {
        guard
            let plan = read.ledger.planning.budgets.first(where: {
                $0.budget.definition.mode == .expenseLimit && $0.budget.metadata.state.isActive
            }),
            let period = NativeBudgetPace.currentPeriod(in: plan, today: today),
            let pace = try? NativeBudgetPace.make(
                plan: plan, period: period, read: read, today: today, rates: rates),
            pace.state == .ready, pace.period.contains(today), let spent = pace.spent, let limit = pace.limit
        else { return nil }
        return .init(
            budgetID: plan.budget.id, spent: spent, limit: limit, through: today,
            daysLeft: today.days(to: pace.period.end), remaining: pace.isOver ? nil : pace.remaining,
            pace: pace)
    }
}
