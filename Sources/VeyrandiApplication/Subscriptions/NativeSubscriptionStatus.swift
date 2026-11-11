import Foundation
public import VeyrandiCore

/// The local tracking state of a subscription on one day. The first matching state wins.
public enum NativeSubscriptionState: Hashable, Sendable {
    case archived
    /// No priced term reaches the day: the end, a cancel or a fixed term is over.
    case ended
    case paused
    /// A cancel ends local tracking after this day.
    case cancelling(FinancialDate)
    case trial
    case prepaid
    /// The terms end on this day, before the end of the horizon.
    case fixedTerm(FinancialDate)
    case active
    /// Deleted: no list shows it.
    case deleted

    /// The group of the Subscriptions list.
    public var group: NativeSubscriptionGroup? {
        switch self {
        case .active, .trial, .prepaid, .fixedTerm: .active
        case .paused, .cancelling: .pausedOrEnding
        case .ended: .ended
        case .archived: .archived
        case .deleted: nil
        }
    }
}

public enum NativeSubscriptionGroup: Hashable, Sendable, CaseIterable { case active, pausedOrEnding, ended, archived }

/// One fact of Coming up on the subscription page.
public enum NativeSubscriptionComingUp: Hashable, Sendable {
    /// The next planned charge; `first` when no charge happened before it.
    case charge(FinancialDate, amount: Money?, first: Bool)
    case trialEnds(FinancialDate)
    case accessEnds(FinancialDate)
}

public enum NativeSubscriptionStatus {
    public static func state(_ plan: SubscriptionPlan, on day: FinancialDate) -> NativeSubscriptionState {
        switch plan.subscription.metadata.state {
        case .trashed: return .deleted
        case .archived: return .archived
        case .active: break
        }
        guard plan.isLive(on: day) else { return .ended }
        if let recurrence = plan.recurrence(on: day), recurrence.terms.pauses.contains(where: { $0.contains(day) }) {
            return .paused
        }
        if let cancel = plan.subscription.profile.cancelOn, cancel >= day { return .cancelling(cancel) }
        if plan.access(.trial, on: day) != nil { return .trial }
        if plan.access(.prepaid, on: day) != nil { return .prepaid }
        let end = plan.terms.filter { $0.metadata.state.hasFinancialEffect }.map(\.effective.end).max()
        if let end, end < plan.horizon.end { return .fixedTerm(end) }
        return .active
    }

    /// The subscriptions of each group of the list, by name. Deleted subscriptions are left out.
    public static func groups(
        _ plans: [SubscriptionPlan], on day: FinancialDate, matching search: String = ""
    ) -> [(group: NativeSubscriptionGroup, plans: [SubscriptionPlan])] {
        let text = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let found = plans.filter { text.isEmpty || $0.subscription.name.lowercased().contains(text) }
        return NativeSubscriptionGroup.allCases.compactMap { group in
            let members = found.filter { state($0, on: day).group == group }
                .sorted { $0.subscription.name.localizedStandardCompare($1.subscription.name) == .orderedAscending }
            return members.isEmpty ? nil : (group, members)
        }
    }

    /// The first planned charge after `day`, for an edit that applies from the next charge.
    public static func nextCharge(_ plan: SubscriptionPlan, after day: FinancialDate) throws -> FinancialDate? {
        let start = try day.adding(days: 1)
        guard start <= plan.horizon.end else { return nil }
        return try plan.chargeDates(in: .init(start: start, end: plan.horizon.end)).first
    }

    /// The next charge on or after `day`, the end of a trial, and the end of declared access, in date order.
    public static func comingUp(
        _ plan: SubscriptionPlan, on day: FinancialDate
    ) throws -> [NativeSubscriptionComingUp] {
        guard plan.subscription.metadata.state.isActive, day <= plan.horizon.end else { return [] }
        var items: [(FinancialDate, NativeSubscriptionComingUp)] = []
        let window = try FinancialDateRange(start: max(day, plan.horizon.start), end: plan.horizon.end)
        if let next = try plan.chargeDates(in: window).first {
            let earlier =
                plan.horizon.start < next
                ? try plan.chargeDates(in: .init(start: plan.horizon.start, end: next.adding(days: -1))) : []
            items.append((next, .charge(next, amount: plan.terms(on: next)?.charge.target, first: earlier.isEmpty)))
        }
        for interval in plan.access where interval.metadata.state.hasFinancialEffect && interval.dates.end >= day {
            switch interval.kind {
            case .trial: items.append((interval.dates.end, .trialEnds(interval.dates.end)))
            default: items.append((interval.dates.end, .accessEnds(interval.dates.end)))
            }
        }
        return items.sorted { $0.0 < $1.0 }.map(\.1)
    }

    /// The confirmed expenses of this payee from the first day of the year through `day`, in the currency of the
    /// current terms. A record of another currency is left out. Nil when the subscription has no terms.
    public static func paidThisYear(
        _ plan: SubscriptionPlan, read: LedgerBook, on day: FinancialDate
    ) throws -> Money? {
        guard
            let currency = plan.terms(on: day)?.currency
                ?? plan.terms.last(where: { $0.metadata.state.hasFinancialEffect })?.currency
        else { return nil }
        let start = try FinancialDate(year: day.year, month: 1, day: 1)
        let name = plan.subscription.name.lowercased()
        let payees = Dictionary(read.catalog.counterparties.map { ($0.id, $0.name.lowercased()) }) { first, _ in first }
        var total = Money(.zero, currency: currency)
        for event in read.events
        where event.metadata.state.isActive && event.dates.financialDate >= start && event.dates.financialDate <= day {
            let expenses = event.components.filter { $0.purpose == .expense && $0.amount.currency == currency }
            for component in expenses {
                let payee = component.counterparty.flatMap { payees[$0.id] }
                let matches =
                    component.counterparty.map { $0.id == plan.subscription.counterparty?.id } == true
                    || payee == name
                if matches { total = try total.adding(component.amount) }
            }
        }
        return total
    }
}
