import VeyrandiCore

struct RemainingSubscriptionFixture {
    let finance: FinancialEngineFixture
    let subscription: Subscription
    let rule: RecurrenceRule
    let terms: RecurrenceTerms
    let price: SubscriptionTerms
    let period: FinancialDateRange
    let context: FinancialCalculationContext
    init() throws {
        finance = try FinancialEngineFixture()
        period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 1, day: 1),
            end: FinancialDate(year: 2026, month: 12, day: 31))
        terms = try RecurrenceTerms(
            metadata: finance.metadata, effective: period,
            settings: .init(schedule: .yearly(every: 1, month: 1, day: 1), clock: .init(timeZoneIdentifier: "UTC")))
        rule = try RecurrenceRule(
            metadata: finance.metadata, name: "Annual",
            terms: [.init(spaceID: finance.metadata.spaceID, id: terms.id)])
        subscription = try Subscription(
            metadata: finance.metadata, name: "Service",
            recurrence: .init(spaceID: finance.metadata.spaceID, id: rule.id))
        price = try SubscriptionTerms(
            metadata: finance.metadata,
            subscription: .init(spaceID: finance.metadata.spaceID, id: subscription.id), effective: period,
            currency: .usd,
            charge: .init(
                low: Money("120", currency: .usd), target: Money("120", currency: .usd),
                high: Money("120", currency: .usd)))
        context = try FinancialCalculationContext(basis: finance.basis, cutoff: finance.day, reportingCurrency: .usd)
    }
    func input(access: [ServiceInterval] = []) -> SubscriptionCostInput {
        var records = SubscriptionCostRecords()
        records.recurrenceTerms = [.init(terms: terms, anchor: terms.effective.start)]
        records.terms = [price]
        records.access = access
        return .init(subscription: subscription, rule: rule, period: period, ledger: finance.book, records: records)
    }
}
