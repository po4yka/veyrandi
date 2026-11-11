public import VeyrandiCore

/// The planned cost of the next 12 months of one subscription type, in the plot currency.
public struct NativeSubscriptionTypeCost: Hashable, Sendable, Identifiable {
    public let kind: SubscriptionKind
    public let total: Money
    public let count: Int
    public var id: SubscriptionKind { kind }
}

/// The next 12 months of planned charges against the payments that the records hold for the last 12 months.
public struct NativeSubscriptionYearComparison: Hashable, Sendable {
    public let next: Money
    /// Recorded expenses of the tracked payees in the 12 months before this month, in the plot currency.
    public let last: Money
    /// Recorded payments in another currency, left out of `last` because no rate is assumed.
    public let lastOtherCurrency: Int
    /// `next` minus `last`.
    public var change: Money? { try? next.subtracting(last) }
}

/// The planned charges of one type in one month, for the stacked By type columns.
public struct NativeSubscriptionTypeMonth: Hashable, Sendable, Identifiable {
    public let month: FinancialDate
    public let kind: SubscriptionKind
    public let total: Money
    public var id: String { NativeSubscriptionPlan.monthKey(month) + "." + kind.rawValue }
}

/// The running totals of the comparison: month 1 to 12 of the next 12 months, planned, and of the last 12 months,
/// recorded. Each list holds 12 values in the plot currency.
public struct NativeSubscriptionCumulative: Hashable, Sendable {
    public let next: [Money]
    public let last: [Money]
}

public enum NativeSubscriptionTypeCosts {
    /// One column part per month and type with a planned charge, in month order. The parts of a month add up to the
    /// month total.
    public static func monthly(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan]
    ) throws -> [NativeSubscriptionTypeMonth] {
        guard let currency = plan.currency else { return [] }
        let kinds = Dictionary(
            owners.map { ($0.subscription.id, $0.subscription.profile.kind) }, uniquingKeysWith: { first, _ in first })
        return try plan.months.flatMap { month in
            var totals: [SubscriptionKind: Money] = [:]
            for charge in month.charges where charge.amount.currency == currency {
                let kind = kinds[charge.subscriptionID] ?? .other
                totals[kind] = try (totals[kind] ?? Money(.zero, currency: currency)).adding(charge.amount)
            }
            return totals.sorted { $0.key.rawValue < $1.key.rawValue }
                .map { NativeSubscriptionTypeMonth(month: month.start, kind: $0.key, total: $0.value) }
        }
    }

    /// The running totals by month: the next 12 months from the plan, the last 12 months from the records of the
    /// tracked payees. A record in another currency is left out.
    public static func cumulative(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan], ledger: LedgerBook, today: FinancialDate
    ) throws -> NativeSubscriptionCumulative? {
        guard let currency = plan.currency, plan.months.count == 12 else { return nil }
        var running = Money(.zero, currency: currency)
        let next = try plan.months.map { month in
            running = try running.adding(month.total)
            return running
        }
        let starts = try (0..<12).map { try NativeSubscriptionPlan.firstDay(ofMonthAt: $0 - 12, from: today) }
        let end = try NativeSubscriptionPlan.firstDay(ofMonthAt: 0, from: today).adding(days: -1)
        var byMonth = Array(repeating: Money(.zero, currency: currency), count: 12)
        var seen: Set<EntityID<EventComponent>> = []
        for owner in owners where owner.subscription.metadata.state.hasFinancialEffect {
            for candidate in SubscriptionChargeChecks.candidates(for: owner, ledger: ledger, today: end)
            where candidate.date >= starts[0] && candidate.amount.currency == currency
                && seen.insert(candidate.component).inserted
            {
                let index = starts.lastIndex { $0 <= candidate.date } ?? 0
                byMonth[index] = try byMonth[index].adding(candidate.amount)
            }
        }
        running = Money(.zero, currency: currency)
        let last = try byMonth.map { value in
            running = try running.adding(value)
            return running
        }
        return .init(next: next, last: last)
    }

    /// One row per type with a planned charge in the window, largest first; the rows add up to the plan total.
    public static func make(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan]
    ) throws -> [NativeSubscriptionTypeCost] {
        guard let currency = plan.currency else { return [] }
        let kinds = Dictionary(
            owners.map { ($0.subscription.id, $0.subscription.profile.kind) }, uniquingKeysWith: { first, _ in first })
        var totals: [SubscriptionKind: (Money, Int)] = [:]
        for row in plan.rows {
            let kind = kinds[row.subscriptionID] ?? .other
            let current = totals[kind] ?? (Money(.zero, currency: currency), 0)
            totals[kind] = (try current.0.adding(row.total), current.1 + 1)
        }
        return totals.map { NativeSubscriptionTypeCost(kind: $0.key, total: $0.value.0, count: $0.value.1) }
            .sorted { ($1.total.amount, $0.kind.rawValue) < ($0.total.amount, $1.kind.rawValue) }
    }

    public static func comparison(
        plan: NativeSubscriptionPlan, owners: [SubscriptionPlan], ledger: LedgerBook, today: FinancialDate
    ) throws -> NativeSubscriptionYearComparison? {
        guard let currency = plan.currency, let next = plan.total else { return nil }
        let start = try NativeSubscriptionPlan.firstDay(ofMonthAt: -12, from: today)
        let end = try NativeSubscriptionPlan.firstDay(ofMonthAt: 0, from: today).adding(days: -1)
        var seen: Set<EntityID<EventComponent>> = []
        var last = Money(.zero, currency: currency)
        var other = 0
        for owner in owners where owner.subscription.metadata.state.hasFinancialEffect {
            for candidate in SubscriptionChargeChecks.candidates(for: owner, ledger: ledger, today: end)
            where candidate.date >= start && seen.insert(candidate.component).inserted {
                if candidate.amount.currency == currency {
                    last = try last.adding(candidate.amount)
                } else {
                    other += 1
                }
            }
        }
        return .init(next: next, last: last, lastOtherCurrency: other)
    }
}
