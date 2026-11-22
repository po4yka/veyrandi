public import Foundation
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

    /// Accepted charges and refunds from the first day of the year through the financial cutoff.
    public static func paidThisYear(
        _ plan: SubscriptionPlan, read: FinancialEngineRead, on day: FinancialDate,
        rates: [ExchangeRateBasis] = []
    ) throws -> Money? {
        let start = try FinancialDate(year: day.year, month: 1, day: 1)
        let result = try NativeSubscriptionPreparation.evaluate(
            plan, read: read, cutoff: day, period: .init(start: start, end: day), rates: rates)
        guard !result.gaps.contains("subscription actual FX"), let paid = result.value?.actual else { return nil }
        return try NativeBudgetAnalysis.displayAmount(paid).money
    }

    /// Eligible components that no subscription already claims. Names and merchant hints do not create a link.
    public static func chargeChoices(
        _ plan: SubscriptionPlan, book: LedgerBook, through day: FinancialDate
    ) -> [(event: LedgerEvent, component: EventComponent)] {
        let used = Set(
            book.planning.subscriptions.filter { $0.subscription.metadata.state.hasFinancialEffect }
                .flatMap(\.actualLinks).filter { $0.metadata.state.hasFinancialEffect }.map(\.actual.id))
        return book.events.filter { $0.metadata.state.hasFinancialEffect && $0.dates.financialDate <= day }
            .sorted { $0.dates.financialDate > $1.dates.financialDate }
            .flatMap { event in
                event.components.filter { !used.contains($0.id) && plan.acceptsCharge($0) }.map { (event, $0) }
            }
    }

    public static func changingChargeLink(
        _ component: EntityID<EventComponent>, linked: Bool, plan: SubscriptionPlan,
        book: LedgerBook, on day: FinancialDate, at instant: Date
    ) throws -> SubscriptionPlan {
        var links = plan.actualLinks
        if linked {
            guard
                let choice = chargeChoices(plan, book: book, through: day).first(where: { $0.component.id == component }
                ),
                !links.contains(where: { $0.actual.id == component })
            else { throw DomainValidationError.conflict }
            let space = plan.subscription.metadata.spaceID
            links.append(
                try .init(
                    metadata: RecordMetadata(spaceID: space, createdAt: instant),
                    subscription: .init(spaceID: space, id: plan.subscription.id),
                    actual: .init(spaceID: space, id: component),
                    share: choice.component.amount))
        } else {
            guard let index = links.firstIndex(where: { $0.actual.id == component }) else {
                throw DomainValidationError.missingReference("subscription charge link")
            }
            links.remove(at: index)
        }
        return try .init(
            subscription: plan.subscription, rule: plan.rule, recurrences: plan.recurrences, terms: plan.terms,
            access: plan.access, reportingCurrency: plan.reportingCurrency, horizon: plan.horizon, actualLinks: links)
    }
}
