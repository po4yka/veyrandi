import CostOfLifeCore
import Testing

struct RemainingSubscriptionTests {
    @Test func trialHasZeroCurrentNormalizedServiceCost() throws {
        let fixture = try RemainingSubscriptionFixture()
        let trial = try ServiceInterval(
            metadata: fixture.finance.metadata,
            subscription: .init(spaceID: fixture.finance.metadata.spaceID, id: fixture.subscription.id),
            dates: .init(start: fixture.finance.day, end: fixture.finance.day), kind: .trial)
        let result = try SubscriptionCostEngine.evaluate(
            fixture.input(access: [trial]),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.normalizedMonthly.target?.value == .zero)
        #expect(result.value?.scheduled.target?.value == ExactRational(try ExactDecimal("120")))
        #expect(result.value?.trialDays == 1)
    }
}

extension RemainingSubscriptionTests {
    @Test func subscriptionGlobalActualSharesCannotExceedCharge() throws {
        let fixture = try RemainingSubscriptionFixture()
        let event = try fixture.finance.expense("100")
        let part = try #require(event.components.first)
        let ledger = try LedgerBook(
            spaceID: fixture.finance.metadata.spaceID,
            accounts: [fixture.finance.account], units: [fixture.finance.unit], openings: [fixture.finance.opening],
            events: [event])
        let second = try Subscription(
            metadata: fixture.finance.metadata, name: "Other", recurrence: fixture.subscription.recurrence)
        var records = fixture.input().records
        records.subscriptions = [fixture.subscription, second]
        records.actualLinks = try [fixture.subscription, second].map {
            try SubscriptionActualLink(
                metadata: fixture.finance.metadata,
                subscription: .init(spaceID: fixture.finance.metadata.spaceID, id: $0.id),
                actual: .init(spaceID: fixture.finance.metadata.spaceID, id: part.id),
                share: Money("60", currency: .usd))
        }
        let input = SubscriptionCostInput(
            subscription: fixture.subscription, rule: fixture.rule,
            period: fixture.period, ledger: ledger, records: records)
        #expect(throws: DomainValidationError.self) {
            try SubscriptionCostEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
        }
    }
}

extension RemainingSubscriptionTests {
    @Test func annualScheduledAndNormalizedDoNotCreateActuals() throws {
        let fixture = try RemainingSubscriptionFixture()
        let result = try SubscriptionCostEngine.evaluate(
            fixture.input(), context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.actual.value == .zero)
        #expect(result.value?.scheduled.target?.value == ExactRational(try ExactDecimal("120")))
        #expect(result.value?.normalizedMonthly.target?.value == ExactRational(try ExactDecimal("10")))
        #expect(result.value?.scheduledDates.count == 1)
    }
    @Test func overlappingAccessIntervalsAreUnioned() throws {
        let fixture = try RemainingSubscriptionFixture()
        let ref = ScopedReference<Subscription>(spaceID: fixture.finance.metadata.spaceID, id: fixture.subscription.id)
        let interval = try ServiceInterval(
            metadata: fixture.finance.metadata, subscription: ref,
            dates: .init(start: fixture.finance.day, end: fixture.finance.day.adding(days: 2)), kind: .active)
        let prepaid = try ServiceInterval(
            metadata: fixture.finance.metadata, subscription: ref,
            dates: interval.dates, kind: .prepaid)
        let result = try SubscriptionCostEngine.evaluate(
            fixture.input(access: [interval, prepaid]),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.activeDays == 3)
    }
}
