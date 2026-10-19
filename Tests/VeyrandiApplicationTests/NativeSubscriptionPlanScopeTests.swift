import Testing
import VeyrandiCore

@testable import VeyrandiApplication

private typealias PlanFixture = NativeSubscriptionPlanFixture

/// Which records of a plan decide the currency of its charges and whether its schedule counts.
struct NativeSubscriptionPlanScopeTests {
    /// The record of a subscription that is archived while the subscription itself stays active.
    enum InactiveRecord: CaseIterable {
        case rule, recurrence
    }

    // A past term in another currency does not decide the currency of the window: only the terms that price a day
    // of the window do (the edit form keeps the old terms with their currency when the price changes).
    @Test func aCurrencyThatEndedBeforeTheWindowDoesNotKeepTheSubscriptionOutOfThePlot() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let switched = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 9, 30), amount: "9.99", currency: .usd),
                .init(first: fixture.day(2026, 10, 1), last: end, amount: "8.99"),
            ])
        let plan = try fixture.project([switched])
        // 12 charges of 8.99 = 107.88 in the reporting currency.
        #expect(plan.otherCurrency.isEmpty)
        #expect(plan.rows.map(\.name) == ["Music streaming"])
        #expect(plan.chargeCount == 12)
        #expect(plan.total == (try fixture.money("107.88")))
    }

    @Test func aCurrencyChangeInsideTheWindowListsTheSubscriptionAsAnotherCurrency() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let switched = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 12, 14), amount: "9.99", currency: .usd),
                .init(first: fixture.day(2026, 12, 15), last: end, amount: "8.99"),
            ])
        let plan = try fixture.project([switched])
        // The window holds USD and EUR prices of one subscription, so no sum in one currency exists.
        #expect(plan.rows.isEmpty)
        #expect(plan.chargeCount == 0)
        #expect(plan.total == (try fixture.money("0")))
        let listed = try #require(plan.otherCurrency.first)
        #expect(plan.otherCurrency.count == 1)
        #expect(listed.name == "Music streaming")
        #expect(listed.total == nil)
        #expect(listed.chargeCount == 12)
    }

    @Test func aSubscriptionPricedInAnotherCurrencyOnlyInTheWindowKeepsItsOriginalAmount() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let switched = try fixture.plan(
            "Hosting", .monthly(every: 1, day: 7), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 9, 30), amount: "4.00"),
                .init(first: fixture.day(2026, 10, 1), last: end, amount: "5.00", currency: .usd),
            ])
        let plan = try fixture.project([switched])
        // The EUR term ended before the window: 12 charges of USD 5.00 stay out of the plot at their own amount.
        #expect(plan.rows.isEmpty)
        #expect(plan.otherCurrency.first?.total == (try fixture.money("60.00", .usd)))
    }

    // The engine records a gap for an inactive rule and for inactive recurrence terms; the plan reports a gap on
    // every date and never a zero, and the plan is incomplete.
    @Test(arguments: InactiveRecord.allCases)
    func aSubscriptionWithAnInactiveScheduleIsAGapAndAgreesWithTheEngine(inactive: InactiveRecord) throws {
        let fixture = try PlanFixture()
        let states =
            inactive == .rule ? PlanFixture.States(rule: .archived) : PlanFixture.States(recurrence: .archived)
        let first = try fixture.day(2026, 10, 1)
        let end = try fixture.day(2027, 9, 30)
        let window = try FinancialDateRange(start: first, end: end)
        let source = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: first, through: end,
            prices: [.init(first: first, last: end, amount: "9.99")], horizon: window, states: states)
        let plan = try fixture.project([source])
        #expect(plan.gaps.count == 12)
        #expect(plan.chargeCount == 0)
        #expect(!plan.isComplete)
        #expect(plan.months.allSatisfy { $0.hasGap && $0.total.isZero })
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        let result = try NativeSubscriptionPreparation.evaluate(source, read: read, cutoff: first)
        #expect(!result.gaps.isEmpty)
    }
}
