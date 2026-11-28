import Foundation
import Testing
import VeyrandiCore

struct SubscriptionExposureOrderTests {
    private func plan(
        _ fixture: RemainingSubscriptionFixture, name: String, paidFrom account: Account?
    ) throws -> SubscriptionPlan {
        let metadata = fixture.finance.metadata
        let space = metadata.spaceID
        let subscription = try Subscription(
            metadata: metadata, name: name, recurrence: .init(spaceID: space, id: fixture.rule.id),
            profile: SubscriptionProfile(paymentAccount: account.map { .init(spaceID: space, id: $0.id) }))
        let price = try SubscriptionTerms(
            metadata: metadata, subscription: .init(spaceID: space, id: subscription.id),
            effective: fixture.period, currency: .usd, charge: fixture.price.charge)
        return try SubscriptionPlan(
            subscription: subscription, rule: fixture.rule,
            recurrences: [.init(terms: fixture.terms, anchor: fixture.terms.effective.start)], terms: [price],
            access: [], reportingCurrency: .usd, horizon: fixture.period)
    }

    private func accounts(_ fixture: RemainingSubscriptionFixture) throws -> (Account, Account) {
        (
            try Account(metadata: fixture.finance.metadata, name: "First card", type: .bank),
            try Account(metadata: fixture.finance.metadata, name: "Second card", type: .bank)
        )
    }

    @Test func exposureGroupsFollowTheAccountOrderAndEndWithUnassigned() throws {
        let fixture = try RemainingSubscriptionFixture()
        let today = try FinancialDate(year: 2026, month: 11, day: 18)
        let (first, second) = try accounts(fixture)
        let plans = [
            try plan(fixture, name: "A", paidFrom: first), try plan(fixture, name: "B", paidFrom: second),
            try plan(fixture, name: "C", paidFrom: nil),
        ]
        let result = try SubscriptionPortfolio.exposure(plans, accounts: [second, first], today: today)
        #expect(result.map(\.account) == [second.id, first.id, nil])
        let ten = try Money("10", currency: .usd)
        #expect(result.allSatisfy { $0.monthlyTotals == [ten] })
        #expect(result.allSatisfy { $0.unpriced == 0 })
    }

    @Test func exposureGroupsOutsideTheAccountListFollowTheirIdentifiers() throws {
        let fixture = try RemainingSubscriptionFixture()
        let today = try FinancialDate(year: 2026, month: 11, day: 18)
        let (first, second) = try accounts(fixture)
        let plans = [try plan(fixture, name: "A", paidFrom: first), try plan(fixture, name: "B", paidFrom: second)]
        let result = try SubscriptionPortfolio.exposure(plans, accounts: [], today: today)
        let expected = [first.id, second.id].sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
        #expect(result.map(\.account) == expected)
        let reversed = try SubscriptionPortfolio.exposure(plans.reversed(), accounts: [], today: today)
        #expect(reversed.map(\.account) == expected)
    }
}
