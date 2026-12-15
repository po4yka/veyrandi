import Foundation
public import VeyrandiCore

public struct NativeConversationBudget: Hashable, Sendable, Identifiable {
    public let id: String
    public let budget: ScopedReference<Budget>
    public let name: String
    public let period: FinancialDateRange
    public let limit: Money
    public let spent: Money
    public init(
        id: String, budget: ScopedReference<Budget>, name: String, period: FinancialDateRange, limit: Money,
        spent: Money
    ) {
        self.id = id; self.budget = budget; self.name = name; self.period = period; self.limit = limit
        self.spent = spent
    }
}

public struct NativeConversationCharge: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let date: FinancialDate
    public let amount: Money
    public init(id: String, name: String, date: FinancialDate, amount: Money) {
        self.id = id; self.name = name; self.date = date; self.amount = amount
    }
}

public extension NativeConversationDomain {
    func count(read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis] = []) -> Int {
        switch self {
        case .budgets: NativeConversationDomainSource.budgets(read: read, cutoff: cutoff, rates: rates).count
        case .subscriptions: NativeConversationDomainSource.subscriptions(read: read, cutoff: cutoff).count
        case .planned: NativeConversationDomainSource.planned(read: read, cutoff: cutoff).count
        }
    }
}

enum NativeConversationDomainSource {
    static let limit = 20

    static func context(
        _ base: NativeConversationContext, domains: Set<NativeConversationDomain>, read: FinancialEngineRead,
        cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) -> NativeConversationContext {
        .init(
            thread: base.thread, records: base.records, categories: base.categories, tags: base.tags,
            accounts: base.accounts,
            budgets: domains.contains(.budgets) ? budgets(read: read, cutoff: cutoff, rates: rates) : [],
            subscriptions: domains.contains(.subscriptions) ? subscriptions(read: read, cutoff: cutoff) : [],
            planned: domains.contains(.planned) ? planned(read: read, cutoff: cutoff) : [])
    }

    static func budgets(
        read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis] = []
    ) -> [NativeConversationBudget] {
        let plans = read.ledger.planning.budgets
            .filter { $0.budget.metadata.state.isActive && $0.budget.definition.mode == .expenseLimit }
            .sorted { left, right in
                (left.budget.definition.name, left.budget.id.rawValue.uuidString)
                    < (right.budget.definition.name, right.budget.id.rawValue.uuidString)
            }
        var result: [NativeConversationBudget] = []
        for plan in plans where result.count < limit {
            guard let period = NativeBudgetPace.currentPeriod(in: plan, today: cutoff) else { continue }
            let evaluation: NativeBudgetEvaluation
            do {
                evaluation = try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: cutoff, rates: rates)
            } catch {
                NativeFailureLog.record("conversation budget evaluation", error)
                continue
            }
            guard
                let calculation = evaluation.calculation.value?.first(where: { $0.period == period.id }),
                calculation.isComplete, let limit = NativeBudgetFigure(calculation.capacity),
                let spent = NativeBudgetFigure(calculation.spending)
            else { continue }
            result.append(
                .init(
                    id: "b\(result.count + 1)", budget: .init(spaceID: read.basis.spaceID, id: plan.budget.id),
                    name: plan.budget.definition.name, period: period.definition.dates, limit: limit.money,
                    spent: spent.money))
        }
        return result
    }

    static func subscriptions(read: FinancialEngineRead, cutoff: FinancialDate) -> [NativeConversationCharge] {
        let end: FinancialDate
        do {
            end = try cutoff.adding(days: 366)
        } catch {
            NativeFailureLog.record("conversation subscription window", error)
            return []
        }
        guard let window = FinancialDateRange(checkedStart: cutoff, end: end) else { return [] }
        let next = read.ledger.planning.subscriptions
            .filter { $0.subscription.metadata.state.isActive }
            .compactMap { plan -> NativeSubscriptionCharge? in
                do {
                    return try NativeSubscriptionExpansion(plan: plan, window: window).charges.first
                } catch {
                    NativeFailureLog.record("conversation subscription expansion", error)
                    return nil
                }
            }
            .sorted { ($0.date, $0.name, $0.id) < ($1.date, $1.name, $1.id) }
            .prefix(limit)
        return next.enumerated().map { index, charge in
            .init(id: "s\(index + 1)", name: charge.name, date: charge.date, amount: charge.amount)
        }
    }

    static func planned(read: FinancialEngineRead, cutoff: FinancialDate) -> [NativeConversationCharge] {
        let rows: [NativeRepeatingPaymentRow]
        do {
            rows = try NativeOccurrenceAgenda.rules(in: read.ledger, asOf: cutoff)
        } catch {
            NativeFailureLog.record("conversation planned payments", error)
            return []
        }
        let next = rows.filter { !$0.isIncome }.compactMap(\.next)
            .sorted { ($0.dueDate, $0.name, $0.id) < ($1.dueDate, $1.name, $1.id) }
            .prefix(limit)
        return next.enumerated().map { index, payment in
            .init(id: "p\(index + 1)", name: payment.name, date: payment.dueDate, amount: payment.remaining)
        }
    }
}
