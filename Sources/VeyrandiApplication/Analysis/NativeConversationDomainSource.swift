import Foundation
public import VeyrandiCore

/// The current period of one budget, as the run read it.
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

/// The next charge of a subscription, or the next due payment of a planned payment.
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
    /// The items that this domain sends from the read, for the count in the Data scope sheet.
    func count(read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis] = []) -> Int {
        switch self {
        case .budgets: NativeConversationDomainSource.budgets(read: read, cutoff: cutoff, rates: rates).count
        case .subscriptions: NativeConversationDomainSource.subscriptions(read: read, cutoff: cutoff).count
        case .planned: NativeConversationDomainSource.planned(read: read, cutoff: cutoff).count
        }
    }
}

/// The Data scope domains of a run, read from the same accepted read as its records. Each list keeps a stable
/// order, so the same source gives the same value tokens in a thread. An item without a complete exact amount is
/// left out; no amount is estimated.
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

    /// The limit and the recorded spending of the current period of each active expense-limit budget, at the
    /// reviewed rates. A budget with a record that has no rate is incomplete and is left out.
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
            guard let period = NativeBudgetPace.currentPeriod(in: plan, today: cutoff),
                let evaluation = try? NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: cutoff, rates: rates),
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

    /// The next planned charge of each active subscription within a year of the cutoff, at its exact price.
    static func subscriptions(read: FinancialEngineRead, cutoff: FinancialDate) -> [NativeConversationCharge] {
        guard let end = try? cutoff.adding(days: 366), let window = try? FinancialDateRange(start: cutoff, end: end)
        else { return [] }
        let next = read.ledger.planning.subscriptions
            .filter { $0.subscription.metadata.state.isActive }
            .compactMap { plan in (try? NativeSubscriptionExpansion(plan: plan, window: window))?.charges.first }
            .sorted { ($0.date, $0.name, $0.id) < ($1.date, $1.name, $1.id) }
            .prefix(limit)
        return next.enumerated().map { index, charge in
            .init(id: "s\(index + 1)", name: charge.name, date: charge.date, amount: charge.amount)
        }
    }

    /// The next open payment of each active planned payment, with the amount still to pay.
    static func planned(read: FinancialEngineRead, cutoff: FinancialDate) -> [NativeConversationCharge] {
        let rows = (try? NativeOccurrenceAgenda.rules(in: read.ledger, asOf: cutoff)) ?? []
        let next = rows.compactMap(\.next)
            .sorted { ($0.dueDate, $0.name, $0.id) < ($1.dueDate, $1.name, $1.id) }
            .prefix(limit)
        return next.enumerated().map { index, payment in
            .init(id: "p\(index + 1)", name: payment.name, date: payment.dueDate, amount: payment.remaining)
        }
    }
}
