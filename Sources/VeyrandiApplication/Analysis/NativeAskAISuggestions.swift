public import VeyrandiCore

public enum NativeAskAISuggestion: Hashable, Sendable {
    case spending
    case rose(category: String, change: Money)
    case fell(category: String, change: Money)
    case largest(category: String, amount: Money)
    case subscriptions(Money)

    public var domain: NativeConversationDomain? {
        if case .subscriptions = self { .subscriptions } else { nil }
    }
}

public enum NativeAskAISuggestions {
    public static let subscriptionDays = 30

    public static func compute(
        read: FinancialEngineRead, units: Set<EntityID<AccountUnit>>, cutoff: FinancialDate,
        spending: NativeSpendingRequest
    ) -> [NativeAskAISuggestion] {
        var result: [NativeAskAISuggestion] = [.spending]
        if let facts = try? NativeSpendingCalculation.facts(
            units: units, spending: spending, cutoff: cutoff, read: read),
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
