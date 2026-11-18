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

    /// The price of today wins over a later price, whatever the order of the stored terms.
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
}
