import Foundation
public import VeyrandiCore

extension NativeBudgetPace {
    public func shownTime(in lifeTime: NativeLifeTime, today: FinancialDate) -> NativeBudgetTime? {
        guard let time = time(in: lifeTime, today: today), let limit, let spent,
            NativeLifeTime.follows(time.left, NativeLifeTime.difference(limit.exact.value, spent.exact.value)) != nil
        else { return nil }
        return time
    }
}

extension NativeBudgetEnvelopeAnalysis {
    public static func times(
        _ plan: BudgetPlan, rows: [NativeBudgetEnvelopeFigures],
        at source: (read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis]),
        in lifeTime: NativeLifeTime
    ) -> [EntityID<BudgetRule>: NativeBudgetTime] {
        guard let period = currentPeriod(plan, today: source.today) else { return [:] }
        var result: [EntityID<BudgetRule>: NativeBudgetTime] = [:]
        for row in rows {
            guard let rule = plan.rules.first(where: { $0.id == row.ruleID }), let remaining = row.exactRemaining,
                let parts = NativeBudgetPace.lifeParts(plan: plan, period: period, at: source, rules: [rule]),
                let time = NativeBudgetTime(
                    limit: MoneyCalculations.quantity(row.capacity).value, currency: plan.budget.definition.currency,
                    days: Set(parts.map(\.date)).sorted(), parts: parts,
                    basis: min(source.today, period.definition.dates.end), in: lifeTime),
                NativeLifeTime.follows(time.left, remaining.value) != nil
            else { continue }
            result[row.ruleID] = time
        }
        return result
    }
}
