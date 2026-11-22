public import Foundation
public import VeyrandiCore

/// A repeating charge found in the records that no subscription tracks yet (F-110).
public struct NativeSubscriptionFound: Hashable, Sendable, Identifiable {
    public let candidate: SubscriptionDiscoveryCandidate
    public let name: String
    /// The dates of the charges, oldest first.
    public let dates: [FinancialDate]
    /// The latest charge: the amount that a new subscription uses.
    public let latest: Money
    public let schedule: RecurrenceSchedule

    public var id: SubscriptionPattern { candidate.pattern }
}

/// Finds repeating charges in the records and turns the ones that the person picks into subscriptions. Finding
/// creates nothing; only the picked candidates become plans, and no payment is added.
public enum NativeSubscriptionDiscoveryReview {
    public static func found(
        read: FinancialEngineRead, today: FinancialDate, dismissed: Set<SubscriptionPattern> = []
    ) throws -> [NativeSubscriptionFound] {
        let ledger = read.ledger
        let currency = ledger.planning.subscriptions.first?.reportingCurrency ?? ledger.units.first?.currency ?? .eur
        let result = try SubscriptionDiscovery.evaluate(
            ledger: ledger, tracked: ledger.planning.subscriptions.flatMap { $0.effectiveActualLinks(in: ledger) },
            dismissed: dismissed,
            context: .init(basis: read.basis, cutoff: today, reportingCurrency: currency), current: read.basis)
        let tracked = Set(ledger.planning.subscriptions.compactMap(\.subscription.counterparty?.id))
        // A tracked subscription without a payee can only be matched by its name.
        let trackedNames = Set(
            ledger.planning.subscriptions.filter { $0.subscription.counterparty == nil }
                .map { $0.subscription.name.lowercased() })
        let components = Dictionary(
            ledger.events.filter { $0.metadata.state.hasFinancialEffect }.flatMap { event in
                event.components.map { ($0.id, (event.dates.financialDate, $0.amount)) }
            }, uniquingKeysWith: { first, _ in first })
        return (result.value ?? []).compactMap { candidate in
            guard !tracked.contains(candidate.pattern.merchant.id),
                let payee = ledger.catalog.counterparties.first(where: { $0.id == candidate.pattern.merchant.id }),
                !trackedNames.contains(payee.name.lowercased())
            else { return nil }
            let charges = candidate.charges.compactMap { components[$0] }.sorted { $0.0 < $1.0 }
            guard let last = charges.last else { return nil }
            return .init(
                candidate: candidate, name: payee.name, dates: charges.map(\.0), latest: last.1,
                schedule: schedule(candidate.pattern.cadence, last: last.0))
        }
    }

    /// One subscription for a found candidate: the payee, the latest charge (with the observed range when the
    /// price varied), and the latest charge date as the start and the schedule anchor, so the anchor and the charge
    /// day of the schedule agree. Like a new manual subscription, it runs for one year.
    public static func plan(
        _ found: NativeSubscriptionFound, spaceID: SpaceID, today: FinancialDate, at instant: Date
    ) throws -> SubscriptionPlan {
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: instant)
        let start = found.dates.last ?? found.candidate.first
        let dates = try FinancialDateRange(start: start, end: today.adding(days: 364))
        let recurrence = try RecurrenceTerms(
            metadata: metadata, effective: dates,
            settings: RecurrenceSettings(
                schedule: found.schedule, clock: .init(timeZoneIdentifier: TimeZone.current.identifier)))
        let rule = try RecurrenceRule(
            metadata: metadata, name: found.name, terms: [.init(spaceID: spaceID, id: recurrence.id)])
        let owner = try Subscription(
            metadata: metadata, name: found.name, recurrence: .init(spaceID: spaceID, id: rule.id),
            counterparty: found.candidate.pattern.merchant)
        let range = found.candidate.chargeRange
        let charge = try EstimateRange(
            low: range.low ?? found.latest, target: found.latest, high: range.high ?? found.latest)
        let terms = try SubscriptionTerms(
            metadata: metadata, subscription: .init(spaceID: spaceID, id: owner.id), effective: dates,
            currency: found.latest.currency, charge: charge)
        return try .init(
            subscription: owner, rule: rule, recurrences: [.init(terms: recurrence, anchor: start)],
            terms: [terms], access: [], reportingCurrency: found.latest.currency, horizon: dates)
    }

    static func schedule(_ cadence: SubscriptionCadence, last: FinancialDate) -> RecurrenceSchedule {
        switch cadence {
        case .days(let days): .interval(days: days)
        case .months(let months): .monthly(every: months, day: last.day)
        case .years(let years): .yearly(every: years, month: last.month, day: last.day)
        }
    }
}
