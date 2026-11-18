public import VeyrandiCore

/// A question that an empty Ask AI conversation offers, computed from the facts of the current scope. Its figure
/// comes from the finance core; the question that is sent is its plain sentence.
public enum NativeAskAISuggestion: Hashable, Sendable {
    /// The spending of the period.
    case spending
    /// The category with the largest change from the previous period.
    case rose(category: String, change: Money)
    case fell(category: String, change: Money)
    /// The largest category, when the previous period has no spending to compare.
    case largest(category: String, amount: Money)
    /// The subscription charges of the next 30 days.
    case subscriptions(Money)

    /// The Data scope domain that the question needs besides the records.
    public var domain: NativeConversationDomain? {
        if case .subscriptions = self { .subscriptions } else { nil }
    }
}

public enum NativeAskAISuggestions {
    /// The days of the subscription question.
    public static let subscriptionDays = 30

    /// At most three questions: the spending of the period, the largest change or the largest category, and the
    /// subscription charges. A fact that cannot be calculated exactly gives no question.
    public static func compute(
        read: FinancialEngineRead, units: Set<EntityID<AccountUnit>>, cutoff: FinancialDate,
        spending: NativeSpendingRequest
    ) -> [NativeAskAISuggestion] {
        var result: [NativeAskAISuggestion] = [.spending]
        if let facts = try? NativeSpendingCalculation.facts(
            units: units, spending: spending, cutoff: cutoff, read: read),
            // Facts that miss a row without a rate are not exact, so they give no category question.
            facts.complete, let category = category(facts)
        {
            result.append(category)
        }
        if let charges = subscriptions(read: read, cutoff: cutoff) { result.append(.subscriptions(charges)) }
        return result
    }

    private static func category(_ facts: NativeSpendingFacts) -> NativeAskAISuggestion? {
        let named = facts.categories.filter { $0.category != nil && !$0.name.isEmpty }
        if let previous = try? facts.previous, !previous.isZero {
            guard let top = named.first, let change = try? top.change, !change.isZero else { return nil }
            guard change.isNegative else { return .rose(category: top.name, change: change) }
            return (try? change.negated()).map { .fell(category: top.name, change: $0) }
        }
        guard let top = named.filter({ !$0.current.isZero }).max(by: { $0.current.amount < $1.current.amount })
        else { return nil }
        return .largest(category: top.name, amount: top.current)
    }

    /// The sum of the charges of active subscriptions in the next 30 days, when they share one currency.
    private static func subscriptions(read: FinancialEngineRead, cutoff: FinancialDate) -> Money? {
        guard let end = try? cutoff.adding(days: subscriptionDays - 1),
            let window = try? FinancialDateRange(start: cutoff, end: end)
        else { return nil }
        let charges = read.ledger.planning.subscriptions
            .filter { $0.subscription.metadata.state.isActive }
            .flatMap { plan in (try? NativeSubscriptionExpansion(plan: plan, window: window))?.charges ?? [] }
        guard let first = charges.first, charges.allSatisfy({ $0.amount.currency == first.amount.currency }) else {
            return nil
        }
        let total = try? charges.dropFirst().reduce(first.amount) { try $0.adding($1.amount) }
        return total.flatMap { $0.isZero ? nil : $0 }
    }
}
