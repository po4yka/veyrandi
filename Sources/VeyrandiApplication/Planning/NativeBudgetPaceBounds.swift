public import VeyrandiCore

extension NativeBudgetPace {
    public struct Bounds: Hashable, Sendable {
        public let first: EntityID<BudgetPeriod>
        public let last: EntityID<BudgetPeriod>
    }

    public static func bounds(
        in plan: BudgetPlan, earliest: FinancialDate?, latest: FinancialDate?, today: FinancialDate
    ) -> Bounds? {
        let periods = plan.periods.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.definition.dates.start < $1.definition.dates.start }
        guard let current = currentPeriod(in: plan, today: today),
            let now = periods.firstIndex(where: { $0.id == current.id })
        else { return nil }
        var lowest = now
        if let earliest {
            lowest = min(now, periods.firstIndex { $0.definition.dates.end >= earliest } ?? periods.count - 1)
        }
        var highest = now
        if let latest, latest > today {
            highest = max(now, periods.lastIndex { $0.definition.dates.start <= latest } ?? 0)
        }
        return Bounds(first: periods[lowest].id, last: periods[highest].id)
    }

    public static func bounds(in plan: BudgetPlan, read: FinancialEngineRead, today: FinancialDate) -> Bounds? {
        let dates =
            read.ledger.events.filter { $0.metadata.state.hasFinancialEffect }.map(\.dates.financialDate)
            + read.ledger.openings.filter { $0.metadata.state.hasFinancialEffect }.map(\.date)
        return bounds(in: plan, earliest: dates.min(), latest: dates.max(), today: today)
    }

    public static func resolve(
        budget: EntityID<Budget>, period: EntityID<BudgetPeriod>, in read: FinancialEngineRead
    ) -> (plan: BudgetPlan, period: BudgetPeriod)? {
        guard let plan = read.ledger.planning.budgets.first(where: { $0.budget.id == budget }),
            let held = plan.periods.first(where: { $0.id == period })
        else { return nil }
        return (plan, held)
    }
}
