import Foundation

public struct SubscriptionCostLine: Hashable, Sendable {
    public let subscription: EntityID<Subscription>
    public let name: String
    public let kind: SubscriptionKind
    public let chargesPerYear: Int?
    public let monthly: Money?
    public let yearly: Money?
}

public struct SubscriptionOverlap: Hashable, Sendable {
    public let kind: SubscriptionKind
    public let lines: [SubscriptionCostLine]
}

public struct SubscriptionExposure: Hashable, Sendable {
    public let account: EntityID<Account>?
    public let lines: [SubscriptionCostLine]
    public let monthlyTotals: [Money]
    public let unpriced: Int
}

public enum SubscriptionPortfolio {
    public static let usageIntervalDays = 90

    public static func lines(_ plans: [SubscriptionPlan], today: FinancialDate) throws -> [SubscriptionCostLine] {
        try plans.filter { $0.isLive(on: today) }.sorted { $0.subscription.name < $1.subscription.name }.map { plan in
            let price = firstDay(plan.terms.filter(\.metadata.state.hasFinancialEffect).map(\.effective), from: today)
            let schedule = firstDay(
                plan.recurrences.map(\.terms).filter(\.metadata.state.hasFinancialEffect).map(\.effective), from: today)
            let day = max(price, schedule)
            let charge = plan.terms(on: day)?.charge.target
            let recurrence = plan.recurrence(on: day)
            return .init(
                subscription: plan.subscription.id, name: plan.subscription.name, kind: plan.subscription.profile.kind,
                chargesPerYear: try recurrence.flatMap(chargesPerYear),
                monthly: try normalized(charge, recurrence, SubscriptionNormalization.monthly),
                yearly: try normalized(charge, recurrence, SubscriptionNormalization.yearly))
        }
    }

    private static func firstDay(_ ranges: [FinancialDateRange], from today: FinancialDate) -> FinancialDate {
        ranges.filter { $0.end >= today }.map { max($0.start, today) }.min() ?? today
    }

    private static func normalized(
        _ charge: Money?, _ recurrence: AnchoredRecurrenceTerms?,
        _ scale: (Money, RecurrenceSchedule, MissingDayPolicy, FinancialDate?) throws -> Money
    ) throws -> Money? {
        guard let charge, let recurrence else { return nil }
        let settings = recurrence.terms.settings
        return try scale(charge, settings.schedule, settings.missingDay, recurrence.anchor)
    }

    private static func chargesPerYear(_ recurrence: AnchoredRecurrenceTerms) throws -> Int? {
        let settings = recurrence.terms.settings
        let factor = try SubscriptionNormalization.yearlyFactor(
            settings.schedule, missingDay: settings.missingDay, anchor: recurrence.anchor)
        return Int(try factor.quantized(using: DecimalQuantization(scale: 0)).value.canonicalString).map { max(1, $0) }
    }

    public static func totals(_ amounts: [Money]) throws -> [Money] {
        var totals: [String: Money] = [:]
        for money in amounts {
            totals[money.currency.code] = try totals[money.currency.code].map { try $0.adding(money) } ?? money
        }
        return totals.keys.sorted().compactMap { totals[$0] }
    }

    public static func dueForUsageReview(_ plans: [SubscriptionPlan], today: FinancialDate) -> [SubscriptionPlan] {
        plans.filter { plan in
            guard plan.isLive(on: today) else { return false }
            guard let answer = plan.subscription.profile.usage else { return true }
            return answer.inUse && answer.day.days(to: today) > usageIntervalDays
        }
        .sorted { $0.subscription.name < $1.subscription.name }
    }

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
            return (lhs?.rawValue.uuidString ?? "~") < (rhs?.rawValue.uuidString ?? "~")
        }.map { key in
            let group = grouped[key] ?? []
            return .init(
                account: key, lines: group, monthlyTotals: try totals(group.compactMap(\.monthly)),
                unpriced: group.filter { $0.monthly == nil }.count)
        }
    }
}
