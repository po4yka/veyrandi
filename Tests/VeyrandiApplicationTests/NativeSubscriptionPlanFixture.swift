import Foundation
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeSubscriptionPlanFixture {
    struct Price {
        let first: FinancialDate
        let last: FinancialDate
        let amount: String?
        var most: String?
        var currency: Currency = .eur
    }

    struct States {
        var subscription = LifecycleState.active
        var rule = LifecycleState.active
        var recurrence = LifecycleState.active
    }

    let space: SpaceID
    let metadata: RecordMetadata
    let today: FinancialDate

    init(space: SpaceID = SpaceID()) throws {
        self.space = space
        metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 1_790_208_000))
        today = try FinancialDate(year: 2026, month: 9, day: 24)
    }

    func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    func money(_ amount: String, _ currency: Currency = .eur) throws -> Money {
        try Money(amount, currency: currency)
    }

    func steady(
        _ name: String, _ schedule: RecurrenceSchedule, _ amount: String, through end: FinancialDate,
        anchor: FinancialDate? = nil, currency: Currency = .eur, state: LifecycleState = .active
    ) throws -> SubscriptionPlan {
        try plan(
            name, schedule, anchor: anchor ?? today, through: end,
            prices: [.init(first: today, last: end, amount: amount, currency: currency)], pauses: [],
            states: .init(subscription: state))
    }

    func plan(
        _ name: String, _ schedule: RecurrenceSchedule, anchor: FinancialDate, through end: FinancialDate,
        prices: [Price], horizon: FinancialDateRange? = nil, pauses: [FinancialDateRange] = [],
        states: States = .init()
    ) throws -> SubscriptionPlan {
        let horizon = try horizon ?? FinancialDateRange(start: today, end: end)
        let terms = try RecurrenceTerms(
            metadata: record(states.recurrence), effective: FinancialDateRange(start: anchor, end: end),
            settings: RecurrenceSettings(schedule: schedule, clock: ScheduleClock(timeZoneIdentifier: "UTC")),
            pauses: pauses)
        let rule = try RecurrenceRule(
            metadata: record(states.rule), name: name, terms: [.init(spaceID: space, id: terms.id)])
        let owner = try record(states.subscription)
        let subscription = try Subscription(
            metadata: owner, name: name, recurrence: .init(spaceID: space, id: rule.id))
        let priced = try prices.map { price in
            let amount = try price.amount.map { try Money($0, currency: price.currency) }
            let most = try price.most.map { try Money($0, currency: price.currency) }
            return try SubscriptionTerms(
                metadata: metadata, subscription: .init(spaceID: space, id: subscription.id),
                effective: FinancialDateRange(start: price.first, end: price.last), currency: price.currency,
                charge: EstimateRange(low: most == nil ? nil : amount, target: amount, high: most))
        }
        return try SubscriptionPlan(
            subscription: subscription, rule: rule, recurrences: [.init(terms: terms, anchor: anchor)],
            terms: priced, access: [], reportingCurrency: .eur, horizon: horizon)
    }

    func record(_ state: LifecycleState) throws -> RecordMetadata {
        try RecordMetadata(spaceID: space, createdAt: metadata.createdAt, state: state)
    }

    func project(_ plans: [SubscriptionPlan], currency: Currency? = .eur) throws -> NativeSubscriptionPlan {
        try NativeSubscriptionPlan.make(plans: plans, today: today, reportingCurrency: currency)
    }

    func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic subscription plan owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }
}
