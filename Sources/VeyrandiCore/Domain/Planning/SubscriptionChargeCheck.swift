import Foundation

/// A recorded expense that can be the payment of an expected charge. It is a candidate, never evidence of payment.
public struct SubscriptionChargeCandidate: Hashable, Sendable {
    public let event: EntityID<LedgerEvent>
    public let component: EntityID<EventComponent>
    public let date: FinancialDate
    public let amount: Money
}

public enum SubscriptionChargeCheckResult: Hashable, Sendable {
    case matched(SubscriptionChargeCandidate)
    /// One candidate with another amount; `difference` is the candidate minus the planned amount.
    case amountDiffers(SubscriptionChargeCandidate, difference: Money)
    case multiple([SubscriptionChargeCandidate])
    /// No candidate yet, and the match window is still open.
    case waiting
    case notFound
}

public struct SubscriptionChargeCheck: Hashable, Sendable {
    public let subscription: EntityID<Subscription>
    public let name: String
    public let slot: FinancialDate
    public let planned: Money?
    public let result: SubscriptionChargeCheckResult
}

/// Compares the expected charges of the month to today with recorded expenses (planning-models: Subscription
/// charge check). It creates no link, changes no state, and counts nothing as paid.
public enum SubscriptionChargeChecks {
    /// A candidate is at most this many days from the nominal charge date.
    public static let windowDays = 3

    public static func evaluate(
        _ plans: [SubscriptionPlan], ledger: LedgerBook, links: [SubscriptionActualLink] = [], today: FinancialDate
    ) throws -> [SubscriptionChargeCheck] {
        let monthStart = try FinancialDate(year: today.year, month: today.month, day: 1)
        // A record with an active subscription link is already matched, so it is not a candidate.
        var used = Set(links.filter { $0.metadata.state.hasFinancialEffect }.map(\.actual.id))
        var checks: [SubscriptionChargeCheck] = []
        for plan in plans.sorted(by: { $0.subscription.name < $1.subscription.name }) {
            guard plan.subscription.metadata.state.isActive, plan.subscription.metadata.spaceID == ledger.spaceID
            else { continue }
            let pool = candidates(for: plan, ledger: ledger, today: today)
            for slot in try plan.chargeDates(in: .init(start: monthStart, end: today)) {
                guard plan.access(.trial, on: slot) == nil, let terms = plan.terms(on: slot) else { continue }
                let found = pool.filter {
                    !used.contains($0.component) && $0.amount.currency == terms.currency
                        && abs(slot.days(to: $0.date)) <= windowDays
                }
                if found.count == 1, let only = found.first { used.insert(only.component) }
                checks.append(
                    .init(
                        subscription: plan.subscription.id, name: plan.subscription.name, slot: slot,
                        planned: terms.charge.target,
                        result: try result(found, planned: terms.charge.target, slot: slot, today: today)))
            }
        }
        return checks
    }

    private static func result(
        _ found: [SubscriptionChargeCandidate], planned: Money?, slot: FinancialDate, today: FinancialDate
    ) throws -> SubscriptionChargeCheckResult {
        switch found.count {
        case 0: return slot.days(to: today) <= windowDays ? .waiting : .notFound
        case 1:
            let only = found[0]
            guard let planned, planned != only.amount else { return .matched(only) }
            return .amountDiffers(only, difference: try only.amount.subtracting(planned))
        default: return .multiple(found.sorted { $0.date < $1.date })
        }
    }

    /// Active expense components of the subscription's counterparty, or, without one, of a payee with the
    /// subscription name.
    public static func candidates(
        for plan: SubscriptionPlan, ledger: LedgerBook, today: FinancialDate
    ) -> [SubscriptionChargeCandidate] {
        let named = Set(
            ledger.catalog.counterparties.filter {
                $0.name.compare(plan.subscription.name, options: [.caseInsensitive, .diacriticInsensitive])
                    == .orderedSame
            }.map(\.id))
        return ledger.events.flatMap { event -> [SubscriptionChargeCandidate] in
            guard event.metadata.state.isActive, event.dates.financialDate <= today else { return [] }
            return event.components.compactMap { component in
                guard component.purpose == .expense, let payee = component.counterparty,
                    plan.subscription.counterparty.map({ $0.id == payee.id }) ?? named.contains(payee.id)
                else { return nil }
                return .init(
                    event: event.id, component: component.id, date: event.dates.financialDate,
                    amount: component.amount)
            }
        }
    }
}
