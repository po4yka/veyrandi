public import VeyrandiCore

public enum NativeAskAISuggestion: Hashable, Sendable {
    case spending
    case rose(category: String, change: Money, estimated: Bool)
    case fell(category: String, change: Money, estimated: Bool)
    case largest(category: String, amount: Money, estimated: Bool)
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
        do {
            let facts = try NativeSpendingCalculation.facts(
                units: units, spending: spending, cutoff: cutoff, read: read)
            if facts.complete, let category = try category(facts) { result.append(category) }
        } catch {
            NativeFailureLog.record("ask AI category suggestion", error)
        }
        do {
            if let charges = try subscriptions(read: read, cutoff: cutoff) { result.append(.subscriptions(charges)) }
        } catch {
            NativeFailureLog.record("ask AI subscription suggestion", error)
        }
        return result
    }

    private static func category(_ facts: NativeSpendingFacts) throws -> NativeAskAISuggestion? {
        let named = facts.categories.filter { $0.category != nil && !$0.name.isEmpty }
        if try !facts.previous.isZero {
            guard let top = named.first else { return nil }
            let change = top.change
            guard !change.isZero else { return nil }
            guard change.isNegative else {
                return .rose(category: top.name, change: change, estimated: top.amounts.estimates.change)
            }
            return .fell(category: top.name, change: change.negated(), estimated: top.amounts.estimates.change)
        }
        guard let top = named.filter({ !$0.current.isZero }).max(by: { $0.current.amount < $1.current.amount })
        else { return nil }
        return .largest(category: top.name, amount: top.current, estimated: top.amounts.estimates.current)
    }

    private static func subscriptions(read: FinancialEngineRead, cutoff: FinancialDate) throws -> Money? {
        let end = try cutoff.adding(days: subscriptionDays - 1)
        guard let window = FinancialDateRange(checkedStart: cutoff, end: end) else { return nil }
        let charges = try read.ledger.planning.subscriptions
            .filter { $0.subscription.metadata.state.isActive }
            .flatMap { plan in try NativeSubscriptionExpansion(plan: plan, window: window).charges }
        guard let first = charges.first, charges.allSatisfy({ $0.amount.currency == first.amount.currency }) else {
            return nil
        }
        let total = try charges.dropFirst().reduce(first.amount) { try $0.adding($1.amount) }
        return total.isZero ? nil : total
    }
}
