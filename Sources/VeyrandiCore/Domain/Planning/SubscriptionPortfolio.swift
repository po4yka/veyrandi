import Foundation

/// One live subscription with its normalized costs in its own currency.
public struct SubscriptionCostLine: Hashable, Sendable {
    public let subscription: EntityID<Subscription>
    public let name: String
    public let kind: SubscriptionKind
    /// `nil` when the current terms have no price: an unknown price is not a zero.
    public let monthly: Money?
    public let yearly: Money?
}

/// Two or more live subscriptions of one type.
public struct SubscriptionOverlap: Hashable, Sendable {
    public let kind: SubscriptionKind
    public let lines: [SubscriptionCostLine]
}

/// The charging subscriptions of one paying account; `account` is `nil` for subscriptions without one. Totals
/// stay per currency, so no rate is assumed between currencies.
public struct SubscriptionExposure: Hashable, Sendable {
    public let account: EntityID<Account>?
    public let lines: [SubscriptionCostLine]
    public let monthlyTotals: [Money]
    /// Subscriptions whose price is unknown, left out of the totals.
    public let unpriced: Int
}

/// Usage, overlap, and payment exposure of the live subscriptions of a space (planning-models: Subscription usage
/// review, Subscription type and overlap, Subscription payment exposure).
public enum SubscriptionPortfolio {
    /// A yes answer is asked again after this many days.
    public static let usageIntervalDays = 90

    public static func lines(_ plans: [SubscriptionPlan], today: FinancialDate) throws -> [SubscriptionCostLine] {
        try plans.filter { $0.isLive(on: today) }.sorted { $0.subscription.name < $1.subscription.name }.map { plan in
            let day =
                plan.terms.filter { $0.metadata.state.hasFinancialEffect && $0.effective.end >= today }
                .min { $0.effective.start < $1.effective.start }
                .map { max($0.effective.start, today) } ?? today
            let charge = plan.terms(on: day)?.charge.target
            let recurrence = plan.recurrence(on: day)
            return .init(
                subscription: plan.subscription.id, name: plan.subscription.name, kind: plan.subscription.profile.kind,
                monthly: try normalized(charge, recurrence, SubscriptionNormalization.monthly),
                yearly: try normalized(charge, recurrence, SubscriptionNormalization.yearly))
        }
    }

    private static func normalized(
        _ charge: Money?, _ recurrence: AnchoredRecurrenceTerms?,
        _ scale: (Money, RecurrenceSchedule, MissingDayPolicy, FinancialDate?) throws -> Money
    ) throws -> Money? {
        guard let charge, let recurrence else { return nil }
        let settings = recurrence.terms.settings
        return try scale(charge, settings.schedule, settings.missingDay, recurrence.anchor)
    }

    /// Live subscriptions without an answer, or with a yes older than the usage interval.
    public static func dueForUsageReview(_ plans: [SubscriptionPlan], today: FinancialDate) -> [SubscriptionPlan] {
        plans.filter { plan in
            guard plan.isLive(on: today) else { return false }
            guard let answer = plan.subscription.profile.usage else { return true }
            return answer.inUse && answer.day.days(to: today) > usageIntervalDays
        }
        .sorted { $0.subscription.name < $1.subscription.name }
    }

    /// Live subscriptions that the person does not use, with their yearly cost.
    public static func couldSave(_ plans: [SubscriptionPlan], today: FinancialDate) throws -> [SubscriptionCostLine] {
        let unused = Set(plans.filter { $0.subscription.profile.usage?.inUse == false }.map(\.subscription.id))
        return try lines(plans, today: today).filter { unused.contains($0.subscription) }
    }

    public static func overlaps(_ plans: [SubscriptionPlan], today: FinancialDate) throws -> [SubscriptionOverlap] {
        let grouped = Dictionary(grouping: try lines(plans, today: today), by: \.kind)
        return SubscriptionKind.allCases.compactMap { kind in
            guard kind.allowsOverlap, let lines = grouped[kind], lines.count >= 2 else { return nil }
            return .init(kind: kind, lines: lines)
        }
    }

    public static func exposure(
        _ plans: [SubscriptionPlan], accounts: [Account], today: FinancialDate
    ) throws -> [SubscriptionExposure] {
        let lines = try lines(plans, today: today)
        let accountOf = Dictionary(
            plans.map { ($0.subscription.id, $0.subscription.profile.paymentAccount?.id) },
            uniquingKeysWith: { first, _ in first })
        let grouped = Dictionary(grouping: lines) { accountOf[$0.subscription] ?? nil }
        let order = accounts.map(\.id)
        return try grouped.keys.sorted { lhs, rhs in
            let left = lhs.flatMap { order.firstIndex(of: $0) } ?? Int.max
            let right = rhs.flatMap { order.firstIndex(of: $0) } ?? Int.max
            if left != right { return left < right }
            // Groups outside the account list keep a stable order: by account identifier, then no account.
            return (lhs?.rawValue.uuidString ?? "~") < (rhs?.rawValue.uuidString ?? "~")
        }.map { key in
            let group = grouped[key] ?? []
            var totals: [String: Money] = [:]
            for money in group.compactMap(\.monthly) {
                totals[money.currency.code] = try totals[money.currency.code].map { try $0.adding(money) } ?? money
            }
            return .init(
                account: key, lines: group, monthlyTotals: totals.keys.sorted().compactMap { totals[$0] },
                unpriced: group.filter { $0.monthly == nil }.count)
        }
    }
}
