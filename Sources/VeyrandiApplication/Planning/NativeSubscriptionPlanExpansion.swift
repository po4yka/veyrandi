import VeyrandiCore

/// The planned charges, the gaps, and the price changes of one subscription inside the window. The nominal slot
/// date selects the price terms and is the reported date, as `SubscriptionCostEngine` does; a moved due date
/// changes neither. A paused or skipped slot costs nothing.
struct NativeSubscriptionExpansion {
    let subscriptionID: EntityID<Subscription>
    let name: String
    /// The distinct currencies of the price terms that price a day of the scope (the window inside the horizon and
    /// the end), in order of appearance. A term that ended before the window or starts after the end of the plan
    /// does not decide the currency of the charges.
    let currencies: [Currency]
    let charges: [NativeSubscriptionCharge]
    let gaps: [NativeSubscriptionPlanGap]
    let priceChanges: [NativeSubscriptionPriceChange]
    /// The last day on which the subscription can charge: the earliest end of the horizon, the schedule, and the
    /// price terms. It can lie after the window.
    let end: FinancialDate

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
    }

    /// The total of the charges in `currency`.
    func total(in currency: Currency) throws -> Money {
        try charges.reduce(Money(.zero, currency: currency)) { try $0.adding($1.amount) }
    }

    /// The row of a subscription in another currency: the original 12-month amount when one currency applies and
    /// every charge date has a price.
    func otherCurrencyRow() throws -> NativeSubscriptionOtherCurrencyRow {
        let single = currencies.count == 1 && gaps.isEmpty ? currencies.first : nil
        return .init(
            subscriptionID: subscriptionID, name: name, total: try single.map { try total(in: $0) },
            chargeCount: charges.count)
    }

    /// No charge falls after the earliest end of the horizon, the schedule, and the price terms: terms that all
    /// ended mean the subscription costs nothing afterwards.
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

    /// The currencies of the terms that overlap the scope; a plan with no scope has none.
    private static func currencies(of prices: [SubscriptionTerms], within scope: FinancialDateRange?) -> [Currency] {
        guard let scope else { return [] }
        let overlapping = prices.filter { $0.effective.start <= scope.end && scope.start <= $0.effective.end }
        return overlapping.reduce(into: [Currency]()) { if !$0.contains($1.currency) { $0.append($1.currency) } }
    }

    /// The engine calculates no cost for an inactive rule or inactive recurrence terms and records a gap; the plan
    /// reports every date of such a schedule as a gap, so its total is never a known zero.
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
            charges.append(.init(subscriptionID: id, name: name, date: date, amount: amount))
        }
        return (charges.sorted { $0.date < $1.date }, gaps.sorted { $0.date < $1.date })
    }

    private static func isPlanned(_ state: CalendarSlotState) -> Bool {
        switch state {
        case .paused, .skipped, .existing(.skipped): false
        default: true
        }
    }

    /// A change is a step to a different price that starts inside the window and before the plan ends.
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
