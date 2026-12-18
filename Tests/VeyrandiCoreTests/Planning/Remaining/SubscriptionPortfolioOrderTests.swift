import Testing
import VeyrandiCore

struct SubscriptionPortfolioOrderTests {
    private func terms(
        _ fixture: RemainingSubscriptionFixture, _ charge: String, from start: FinancialDate, to end: FinancialDate
    ) throws -> SubscriptionTerms {
        let money = try Money(charge, currency: .usd)
        return try SubscriptionTerms(
            metadata: fixture.finance.metadata,
            subscription: .init(spaceID: fixture.finance.metadata.spaceID, id: fixture.subscription.id),
            effective: .init(start: start, end: end), currency: .usd,
            charge: .init(low: money, target: money, high: money))
    }

    @Test func costLineUsesTheCurrentTermsWhateverTheirOrder() throws {
        let fixture = try RemainingSubscriptionFixture()
        let today = try FinancialDate(year: 2026, month: 11, day: 18)
        let current = try terms(
            fixture, "120", from: fixture.period.start, to: FinancialDate(year: 2026, month: 11, day: 30))
        let later = try terms(
            fixture, "240", from: FinancialDate(year: 2026, month: 12, day: 1), to: fixture.period.end)
        for stored in [[current, later], [later, current]] {
            let plan = try SubscriptionPlan(
                subscription: fixture.subscription, rule: fixture.rule,
                recurrences: [.init(terms: fixture.terms, anchor: fixture.terms.effective.start)], terms: stored,
                access: [], reportingCurrency: .usd, horizon: fixture.period)
            let line = try #require(try SubscriptionPortfolio.lines([plan], today: today).first)
            #expect(line.monthly == (try Money("10", currency: .usd)))
            #expect(line.yearly == (try Money("120", currency: .usd)))
        }
    }

    @Test func costLineHasThePriceWhenTheScheduleStartsAfterToday() throws {
        let fixture = try RemainingSubscriptionFixture()
        let today = try FinancialDate(year: 2026, month: 9, day: 24)
        let first = try FinancialDate(year: 2026, month: 9, day: 28)
        let schedule = try RecurrenceTerms(
            metadata: fixture.finance.metadata, effective: .init(start: first, end: fixture.period.end),
            settings: .init(schedule: .monthly(every: 1, day: 28), clock: .init(timeZoneIdentifier: "UTC")))
        let space = fixture.finance.metadata.spaceID
        let rule = try RecurrenceRule(
            metadata: fixture.finance.metadata, name: "Monthly", terms: [.init(spaceID: space, id: schedule.id)])
        let subscription = try Subscription(
            metadata: fixture.finance.metadata, name: "Service", recurrence: .init(spaceID: space, id: rule.id))
        let money = try Money("9.99", currency: .usd)
        let price = try SubscriptionTerms(
            metadata: fixture.finance.metadata, subscription: .init(spaceID: space, id: subscription.id),
            effective: .init(start: today, end: fixture.period.end), currency: .usd,
            charge: .init(low: money, target: money, high: money))
        let plan = try SubscriptionPlan(
            subscription: subscription, rule: rule, recurrences: [.init(terms: schedule, anchor: first)],
            terms: [price], access: [], reportingCurrency: .usd, horizon: fixture.period)
        let line = try #require(try SubscriptionPortfolio.lines([plan], today: today).first)
        #expect(line.monthly == (try Money("9.99", currency: .usd)))
        let exposure = try #require(try SubscriptionPortfolio.exposure([plan], accounts: [], today: today).first)
        #expect(exposure.unpriced == 0)
        #expect(exposure.monthlyTotals == [try Money("9.99", currency: .usd)])
    }
}
