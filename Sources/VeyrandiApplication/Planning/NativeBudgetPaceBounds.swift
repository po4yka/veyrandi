public import VeyrandiCore

extension NativeBudgetPace {
    /// The first and the last period that a period stepper reaches (DESIGN.md section 5, design defaults for
    /// charts): Previous stops at the period that holds the earliest record, and Next stops at the current period or
    /// at the latest period with a future-dated record. A period menu still reaches every other period.
    public struct Bounds: Hashable, Sendable {
        public let first: EntityID<BudgetPeriod>
        public let last: EntityID<BudgetPeriod>
    }

    /// The bounds of the stepper for a book whose earliest record has the date `earliest` and whose latest record has
    /// the date `latest`; a missing date means that the book has no record. The current period always lies between
    /// the bounds, so a book without records, or with records after today only, still starts on it. A record before
    /// the first period belongs to the first period, and one after the horizon to the last. `nil` means that the
    /// budget has no period with financial effect.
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

    /// The bounds over every record of the read that has financial effect: events (imported history included) and
    /// opening balances. It scans all records, so call it off the main actor.
    public static func bounds(in plan: BudgetPlan, read: FinancialEngineRead, today: FinancialDate) -> Bounds? {
        let dates =
            read.ledger.events.filter { $0.metadata.state.hasFinancialEffect }.map(\.dates.financialDate)
            + read.ledger.openings.filter { $0.metadata.state.hasFinancialEffect }.map(\.date)
        return bounds(in: plan, earliest: dates.min(), latest: dates.max(), today: today)
    }

    /// The plan and the period that `read` holds for these ids, or `nil` when it holds neither yet. The book can be
    /// ahead of the read right after an edit, and the budget engine refuses a plan that the read does not hold, so a
    /// view that shows a result of the read takes the plan and the period from the read.
    public static func resolve(
        budget: EntityID<Budget>, period: EntityID<BudgetPeriod>, in read: FinancialEngineRead
    ) -> (plan: BudgetPlan, period: BudgetPeriod)? {
        guard let plan = read.ledger.planning.budgets.first(where: { $0.budget.id == budget }),
            let held = plan.periods.first(where: { $0.id == period })
        else { return nil }
        return (plan, held)
    }
}
