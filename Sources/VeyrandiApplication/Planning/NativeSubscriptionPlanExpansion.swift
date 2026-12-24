import VeyrandiCore

struct NativeSubscriptionExpansion {
    let subscriptionID: EntityID<Subscription>
    let name: String
    let currencies: [Currency]
    let charges: [NativeSubscriptionCharge]
    let gaps: [NativeSubscriptionPlanGap]
    let priceChanges: [NativeSubscriptionPriceChange]
    let end: FinancialDate
    let cancelled: Bool

    init(plan: SubscriptionPlan, window: FinancialDateRange) throws {
        let prices = plan.terms.filter { $0.metadata.state.hasFinancialEffect }
            .sorted { $0.effective.start < $1.effective.start }
        let end = Self.end(of: plan, prices: prices)
        let scope = try Self.scope(of: window, horizon: plan.horizon, end: end)
        let resolved = try Self.resolve(plan, prices: prices, scope: scope)
        subscriptionID = plan.subscription.id
        name = plan.subscription.name
        currencies = Self.currencies(of: prices, within: scope)
        charges = resolved.charges
        gaps = resolved.gaps
        priceChanges = Self.changes(prices, within: scope)
        self.end = end
        cancelled = plan.subscription.profile.cancellation != nil
    }

    func total(in currency: Currency) throws -> Money {
        try charges.reduce(Money(.zero, currency: currency)) { try $0.adding($1.amount) }
    }

    func otherCurrencyRow() throws -> NativeSubscriptionOtherCurrencyRow {
        let single = currencies.count == 1 && gaps.isEmpty ? currencies.first : nil
        return .init(
            subscriptionID: subscriptionID, name: name, total: try single.map { try total(in: $0) },
            chargeCount: charges.count)
    }

    private static func end(of plan: SubscriptionPlan, prices: [SubscriptionTerms]) -> FinancialDate {
        let schedules = plan.recurrences.filter { $0.terms.metadata.state.hasFinancialEffect }
        let ends = [schedules.map(\.terms.effective.end).max(), prices.map(\.effective.end).max()].compactMap { $0 }
        return ([plan.horizon.end] + ends).min() ?? plan.horizon.end
    }

    private static func scope(
        of window: FinancialDateRange, horizon: FinancialDateRange, end: FinancialDate
    ) throws -> FinancialDateRange? {
        let lower = max(window.start, horizon.start)
        let upper = min(window.end, end)
        return lower <= upper ? try FinancialDateRange(start: lower, end: upper) : nil
    }

    private static func currencies(of prices: [SubscriptionTerms], within scope: FinancialDateRange?) -> [Currency] {
        guard let scope else { return [] }
        let overlapping = prices.filter { $0.effective.start <= scope.end && scope.start <= $0.effective.end }
        return overlapping.reduce(into: [Currency]()) { if !$0.contains($1.currency) { $0.append($1.currency) } }
    }

    private static func hasReliableSchedule(_ plan: SubscriptionPlan) -> Bool {
        let inactive = plan.recurrences.map(\.terms.metadata.state).filter { $0.hasFinancialEffect && !$0.isActive }
        return plan.rule.metadata.state.isActive && inactive.isEmpty
    }

    private static func resolve(
        _ plan: SubscriptionPlan, prices: [SubscriptionTerms], scope: FinancialDateRange?
    ) throws -> (charges: [NativeSubscriptionCharge], gaps: [NativeSubscriptionPlanGap]) {
        guard let scope else { return ([], []) }
        var charges: [NativeSubscriptionCharge] = []
        var gaps: [NativeSubscriptionPlanGap] = []
        let id = plan.subscription.id
        let name = plan.subscription.name
        let reliable = hasReliableSchedule(plan)
        let slots = try ObligationCalendar.expand(rule: plan.rule, terms: plan.recurrences, within: scope)
        for slot in slots where isPlanned(slot.state) && scope.contains(slot.key.slot) {
            let date = slot.key.slot
            guard reliable, let term = prices.first(where: { $0.effective.contains(date) }),
                let amount = slot.amountOverride ?? term.charge.target, amount.currency == term.currency
            else {
                gaps.append(.init(subscriptionID: id, name: name, date: date))
                continue
            }
            charges.append(
                .init(
                    subscriptionID: id, name: name, date: date, amount: amount,
                    isEstimate: slot.amountOverride == nil && term.charge.isRange))
        }
        return (charges.sorted { $0.date < $1.date }, gaps.sorted { $0.date < $1.date })
    }

    private static func isPlanned(_ state: CalendarSlotState) -> Bool {
        switch state {
        case .paused, .skipped, .existing(.skipped): false
        default: true
        }
    }

    private static func changes(
        _ prices: [SubscriptionTerms], within scope: FinancialDateRange?
    ) -> [NativeSubscriptionPriceChange] {
        zip(prices, prices.dropFirst()).compactMap { previous, next in
            guard scope?.contains(next.effective.start) == true, let oldPrice = previous.charge.target,
                let newPrice = next.charge.target, oldPrice.currency == newPrice.currency,
                oldPrice.amount != newPrice.amount
            else { return nil }
            return .init(day: next.effective.start, oldPrice: oldPrice, newPrice: newPrice)
        }
    }
}
