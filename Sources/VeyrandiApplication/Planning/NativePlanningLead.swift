public import VeyrandiCore

public struct NativePlanningLead: Hashable, Sendable {
    public let budgetID: EntityID<Budget>
    public let spent: NativeBudgetFigure
    public let limit: NativeBudgetFigure
    public let through: FinancialDate
    public let daysLeft: Int
    public let remaining: NativeBudgetFigure?
    public let perDay: NativeBudgetFigure?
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
        let remaining = pace.isOver ? nil : pace.remaining
        return .init(
            budgetID: plan.budget.id, spent: spent, limit: limit, through: today,
            daysLeft: today.days(to: pace.period.end), remaining: remaining,
            perDay: perDay(remaining, today: today, period: pace.period), pace: pace)
    }

    static func perDay(
        _ remaining: NativeBudgetFigure?, today: FinancialDate, period: FinancialDateRange
    ) -> NativeBudgetFigure? {
        guard let remaining else { return nil }
        do {
            let result = try DailyAllowance.evaluate(capacity: remaining.exact, today: today, period: period)
            return NativeBudgetFigure(result.allowance, converted: remaining.isEstimated)
        } catch {
            NativeFailureLog.record("planning lead per day", error)
            return nil
        }
    }
}
