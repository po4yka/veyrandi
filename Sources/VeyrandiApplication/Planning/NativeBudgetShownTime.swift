import Foundation
public import VeyrandiCore

extension NativeBudgetPace {
    private enum EvenTime {
        case none
        case differs
        case shown(even: ExactRational, ahead: ExactRational?)
    }

    public func shownTime(in lifeTime: NativeLifeTime, today: FinancialDate) -> NativeBudgetTime? {
        guard let time = time(in: lifeTime, today: today), let limit, let spent,
            NativeLifeTime.follows(time.left, NativeLifeTime.difference(limit.exact.value, spent.exact.value)) != nil,
            NativeLifeTime.follows(time.spent, spent.exact.value) != nil
        else { return nil }
        if case .differs = evenTime(time) { return nil }
        return time
    }

    public func shownTime(
        in lifeTime: NativeLifeTime, today: FinancialDate, after day: Day
    ) -> (spending: ExactRational, spent: ExactRational, left: ExactRational)? {
        guard let time = shownTime(in: lifeTime, today: today), let limit, let index = days.firstIndex(of: day),
            time.cumulative.indices.contains(index),
            let spending = NativeLifeTime.follows(
                NativeLifeTime.difference(time.cumulative[index], index > 0 ? time.cumulative[index - 1] : .zero),
                day.spending.value),
            let spent = NativeLifeTime.follows(time.cumulative[index], day.cumulative.value),
            let left = NativeLifeTime.follows(
                time.left(after: index), NativeLifeTime.difference(limit.exact.value, day.cumulative.value))
        else { return nil }
        return (spending, spent, left)
    }

    public func evenTime(
        in lifeTime: NativeLifeTime, today: FinancialDate
    ) -> (even: ExactRational, ahead: ExactRational?)? {
        guard let time = shownTime(in: lifeTime, today: today), case .shown(let even, let ahead) = evenTime(time)
        else { return nil }
        return (even, ahead)
    }

    private func evenTime(_ time: NativeBudgetTime) -> EvenTime {
        guard let limit, let even, let amount = even.amount else { return .none }
        do {
            let evenTime = try time.limit.multiplied(by: amount.exact.value.divided(by: limit.exact.value))
            let gap = NativeLifeTime.difference(time.spent, evenTime)
            switch even.status {
            case .ahead(let excess):
                guard let ahead = NativeLifeTime.follows(gap, excess.exact.value) else { return .differs }
                return .shown(even: evenTime, ahead: ahead)
            case .onPace:
                return gap?.isPositive == true && time.left?.isPositive == true
                    ? .differs : .shown(even: evenTime, ahead: nil)
            case .over:
                return .shown(even: evenTime, ahead: nil)
            }
        } catch {
            NativeFailureLog.record("budget even pace time", error)
            return .differs
        }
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
