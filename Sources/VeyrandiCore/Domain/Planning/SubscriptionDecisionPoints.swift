import Foundation

public enum SubscriptionDecisionKind: Hashable, Sendable {
    case trialEnds
    case priceChange(old: Money, new: Money, from: FinancialDate)
    case largeRenewal(charge: Money?, day: FinancialDate)
    case termEnds
    case accountExpires(EntityID<Account>)
}

public struct SubscriptionDecisionPoint: Hashable, Sendable {
    public let subscription: EntityID<Subscription>
    public let name: String
    public let kind: SubscriptionDecisionKind
    public let decideBy: FinancialDate

    public var percentChange: Int? {
        guard case .priceChange(let old, let new, _) = kind, !old.isZero else { return nil }
        do {
            let change = try ExactRational(new.amount).subtracting(ExactRational(old.amount))
                .divided(by: ExactRational(old.amount)).multiplied(by: ExactRational(ExactDecimal(integer: 100)))
                .quantized(using: DecimalQuantization(scale: 0))
            return Int(change.value.canonicalString)
        } catch {
            return nil
        }
    }
}

public enum SubscriptionDecisionPoints {
    public static let horizonDays = 60
    public static let largeRenewalChargesPerYear = 4

    public static func evaluate(
        _ plans: [SubscriptionPlan], accounts: [Account], today: FinancialDate
    ) throws -> [SubscriptionDecisionPoint] {
        let horizon = try FinancialDateRange(start: today, end: today.adding(days: horizonDays))
        var points: [SubscriptionDecisionPoint] = []
        for plan in plans where plan.isLive(on: today) {
            points += try decisions(plan, accounts: accounts, horizon: horizon)
        }
        return points.sorted { ($0.decideBy, $0.name) < ($1.decideBy, $1.name) }
    }

    static func decisions(
        _ plan: SubscriptionPlan, accounts: [Account], horizon: FinancialDateRange
    ) throws -> [SubscriptionDecisionPoint] {
        let today = horizon.start
        func point(_ kind: SubscriptionDecisionKind, _ day: FinancialDate) -> SubscriptionDecisionPoint? {
            horizon.contains(day)
                ? .init(subscription: plan.subscription.id, name: plan.subscription.name, kind: kind, decideBy: day)
                : nil
        }
        var points: [SubscriptionDecisionPoint?] = []
        for interval in plan.access where interval.metadata.state.hasFinancialEffect && interval.dates.end >= today {
            switch interval.kind {
            case .trial: points.append(point(.trialEnds, interval.dates.end))
            case .prepaid, .active: points.append(point(.termEnds, interval.dates.end))
            case .grace: break
            }
        }
        points += try priceChanges(plan, horizon: horizon).map { point($0.kind, $0.day) }
        points += try largeRenewals(plan, horizon: horizon).map { point($0.kind, $0.day) }
        if let expiry = try accountExpiry(plan, accounts: accounts, today: today) {
            points.append(point(.accountExpires(expiry.account), expiry.day))
        }
        return points.compactMap { $0 }
    }

    private static func accountExpiry(
        _ plan: SubscriptionPlan, accounts: [Account], today: FinancialDate
    ) throws -> (account: EntityID<Account>, day: FinancialDate)? {
        guard let account = plan.subscription.profile.paymentAccount,
            let expiry = accounts.first(where: { $0.id == account.id && $0.metadata.state.isActive })?.expiry,
            try !plan.chargeDates(in: .init(start: today, end: max(today, plan.horizon.end))).isEmpty
        else { return nil }
        return (account.id, expiry)
    }

    private static func priceChanges(
        _ plan: SubscriptionPlan, horizon: FinancialDateRange
    ) throws -> [(kind: SubscriptionDecisionKind, day: FinancialDate)] {
        let priced = plan.terms.filter { $0.metadata.state.hasFinancialEffect }.sorted {
            $0.effective.start < $1.effective.start
        }
        var result: [(kind: SubscriptionDecisionKind, day: FinancialDate)] = []
        for (old, new) in zip(priced, priced.dropFirst()) {
            guard new.effective.start > horizon.start, let oldPrice = old.charge.target,
                let newPrice = new.charge.target, oldPrice != newPrice
            else { continue }
            let day = try new.effective.start.adding(days: -1)
            result.append((.priceChange(old: oldPrice, new: newPrice, from: new.effective.start), day))
        }
        return result
    }

    private static func largeRenewals(
        _ plan: SubscriptionPlan, horizon: FinancialDateRange
    ) throws -> [(kind: SubscriptionDecisionKind, day: FinancialDate)] {
        let limit = ExactRational(ExactDecimal(integer: Int64(largeRenewalChargesPerYear)))
        var result: [(kind: SubscriptionDecisionKind, day: FinancialDate)] = []
        for date in try plan.chargeDates(in: .init(start: try horizon.start.adding(days: 1), end: horizon.end)) {
            guard let recurrence = plan.recurrence(on: date),
                try SubscriptionNormalization.yearlyFactor(
                    recurrence.terms.settings.schedule, missingDay: recurrence.terms.settings.missingDay,
                    anchor: recurrence.anchor
                ).compared(to: limit)
                    != .orderedDescending,
                plan.access(.trial, on: date) == nil
            else { continue }
            let kind = SubscriptionDecisionKind.largeRenewal(charge: plan.terms(on: date)?.charge.target, day: date)
            result.append((kind, try date.adding(days: -1)))
        }
        return result
    }
}
