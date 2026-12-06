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
        let (read, today, rates) = source
        guard let period = currentPeriod(plan, today: today) else { return [:] }
        var result: [EntityID<BudgetRule>: NativeBudgetTime] = [:]
        for row in rows {
            guard let rule = plan.rules.first(where: { $0.id == row.ruleID }), let remaining = row.exactRemaining
            else { continue }
            do {
                let context = try FinancialCalculationContext(
                    basis: read.basis, cutoff: today, reportingCurrency: plan.budget.definition.currency, rates: rates)
                var selection = BudgetCalculationSelection()
                selection.rules = [rule]
                let daily = try BudgetEngine.dailySpending(
                    .init(budget: plan.budget, periods: plan.periods, ledger: read.ledger, selection: selection),
                    period: period, context: context, current: read.basis)
                guard daily.gaps.isEmpty, let spending = daily.value else { continue }
                let entries = spending.sorted { $0.key < $1.key }
                let capacity = MoneyCalculations.quantity(row.capacity).value
                let total = try entries.reduce(ExactRational.zero) { try $0.adding($1.value.value) }
                guard try total.compared(to: capacity.subtracting(remaining.value)) == .orderedSame else {
                    throw DomainValidationError.invalidValue("budget envelope daily spending total")
                }
                guard
                    let time = NativeBudgetTime(
                        limit: capacity, currency: plan.budget.definition.currency,
                        spending: entries.map { ($0.key, $0.value.value) },
                        basis: min(today, period.definition.dates.end), in: lifeTime),
                    NativeLifeTime.follows(time.left, remaining.value) != nil
                else { continue }
                result[row.ruleID] = time
            } catch {
                NativeFailureLog.record("budget envelope time", error)
            }
        }
        return result
    }
}
