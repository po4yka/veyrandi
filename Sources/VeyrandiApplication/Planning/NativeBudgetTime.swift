import Foundation
public import VeyrandiCore

public struct NativeBudgetTime: Hashable, Sendable {
    public let limit: ExactRational
    public let cumulative: [ExactRational]

    public var spent: ExactRational { cumulative.last ?? .zero }
    public var left: ExactRational? { NativeLifeTime.difference(limit, spent) }

    public func left(after index: Int) -> ExactRational? {
        guard cumulative.indices.contains(index) else { return nil }
        return NativeLifeTime.difference(limit, cumulative[index])
    }

    public init?(
        limit: ExactRational, currency: Currency, spending: [(day: FinancialDate, amount: ExactRational)],
        basis: FinancialDate, in lifeTime: NativeLifeTime
    ) {
        guard let hours = lifeTime.hours(limit, in: currency, on: basis) else { return nil }
        var total: ExactRational? = .zero
        var cumulative: [ExactRational] = []
        for entry in spending {
            total = NativeLifeTime.sum(total, lifeTime.hours(entry.amount, in: currency, on: entry.day))
            guard let total else { return nil }
            cumulative.append(total)
        }
        self.limit = hours
        self.cumulative = cumulative
    }
}

extension NativeBudgetPace {
    public func time(in lifeTime: NativeLifeTime, today: FinancialDate) -> NativeBudgetTime? {
        guard state == .ready, let limit else { return nil }
        return NativeBudgetTime(
            limit: limit.exact.value, currency: currency,
            spending: days.map { ($0.day, $0.spending.value) },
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
                let capacity = calculation.capacity
            else { continue }
            do {
                let daily = try NativeBudgetPace.dailySpending(
                    plan: plan, period: period, read: read, today: today, rates: rates)
                guard daily.gaps.isEmpty, let spending = daily.value else { continue }
                let entries = spending.sorted { $0.key < $1.key }
                let total = try entries.reduce(ExactRational.zero) { try $0.adding($1.value.value) }
                guard try total.compared(to: calculation.spending.value) == .orderedSame else {
                    throw DomainValidationError.invalidValue("budget period daily spending total")
                }
                result[period.id] = NativeBudgetTime(
                    limit: capacity.value, currency: plan.budget.definition.currency,
                    spending: entries.map { ($0.key, $0.value.value) },
                    basis: min(today, period.definition.dates.end), in: self)
            } catch {
                NativeFailureLog.record("budget period time", error)
            }
        }
        return result
    }
}
