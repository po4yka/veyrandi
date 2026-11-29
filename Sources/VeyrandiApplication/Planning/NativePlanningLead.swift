public import VeyrandiCore

public struct NativePlanningLead: Hashable, Sendable {
    public let budgetID: EntityID<Budget>
    public let spent: NativeBudgetFigure
    public let limit: NativeBudgetFigure
    public let through: FinancialDate
    public let daysLeft: Int
    public let remaining: NativeBudgetFigure?
    public let pace: NativeBudgetPace

    public static func make(
        read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis] = []
    ) -> Self? {
        guard
            let plan = read.ledger.planning.budgets.first(where: {
                $0.budget.definition.mode == .expenseLimit && $0.budget.metadata.state.isActive
            }),
            let period = NativeBudgetPace.currentPeriod(in: plan, today: today)
        else { return nil }
        let pace: NativeBudgetPace
        do {
            pace = try NativeBudgetPace.make(plan: plan, period: period, read: read, today: today, rates: rates)
        } catch {
            NativeFailureLog.record("planning lead pace", error)
            return nil
        }
        guard pace.state == .ready, pace.period.contains(today), let spent = pace.spent, let limit = pace.limit
        else { return nil }
        return .init(
            budgetID: plan.budget.id, spent: spent, limit: limit, through: today,
            daysLeft: today.days(to: pace.period.end), remaining: pace.isOver ? nil : pace.remaining,
            pace: pace)
    }
}
