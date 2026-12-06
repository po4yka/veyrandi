import Foundation
public import VeyrandiCore

public struct NativeBudgetTime: Hashable, Sendable {
    public let limit: ExactRational
    public let cumulative: [ExactRational]

    public var spent: ExactRational { cumulative.last ?? .zero }
    public var left: ExactRational? { NativeLifeTime.difference(limit, spent) }

    public func follows(_ result: BudgetPeriodCalculation) -> Bool {
        NativeLifeTime.follows(left, result.remaining?.value) != nil
            && NativeLifeTime.follows(spent, result.spending.value) != nil
    }

    public func left(after index: Int) -> ExactRational? {
        guard cumulative.indices.contains(index) else { return nil }
        return NativeLifeTime.difference(limit, cumulative[index])
    }

    public init?(
        limit: ExactRational, currency: Currency, days: [FinancialDate], parts: [NativeLifeTimePart],
        basis: FinancialDate, in lifeTime: NativeLifeTime
    ) {
        guard let hours = lifeTime.hours(limit, in: currency, on: basis) else { return nil }
        let byDay = Dictionary(grouping: parts, by: \.date)
        var total: ExactRational? = .zero
        var cumulative: [ExactRational] = []
        for day in days {
            total = NativeLifeTime.sum(total, lifeTime.flow(byDay[day] ?? []).expense)
            guard let total else { return nil }
            cumulative.append(total)
        }
        self.limit = hours
        self.cumulative = cumulative
    }
}

extension NativeBudgetPace {
    public func time(in lifeTime: NativeLifeTime, today: FinancialDate) -> NativeBudgetTime? {
        guard state == .ready, let limit, let lifeParts else { return nil }
        return NativeBudgetTime(
            limit: limit.exact.value, currency: currency, days: days.map(\.day), parts: lifeParts,
            basis: min(today, period.end), in: lifeTime)
    }
}

extension NativeLifeTime {
    public func budgetPeriods(
        plan: BudgetPlan, calculations: [BudgetPeriodCalculation], read: FinancialEngineRead, today: FinancialDate,
        rates: [ExchangeRateBasis]
    ) -> [EntityID<BudgetPeriod>: NativeBudgetTime] {
        guard plan.budget.definition.mode == .expenseLimit else { return [:] }
        var result: [EntityID<BudgetPeriod>: NativeBudgetTime] = [:]
        for period in plan.periods {
            guard let calculation = calculations.first(where: { $0.period == period.id }), calculation.isComplete,
                let capacity = calculation.capacity,
                let parts = NativeBudgetPace.lifeParts(plan: plan, period: period, at: (read, today, rates))
            else { continue }
            result[period.id] = NativeBudgetTime(
                limit: capacity.value, currency: plan.budget.definition.currency,
                days: Set(parts.map(\.date)).sorted(), parts: parts,
                basis: min(today, period.definition.dates.end), in: self)
        }
        return result
    }
}
