import Testing
import VeyrandiCore

@testable import VeyrandiApplication

private typealias PlanFixture = NativeSubscriptionPlanFixture

/// The price history of one subscription: its steps, and the solid and the dashed run of the line.
struct NativeSubscriptionPriceStepsTests {
    @Test func thePriceHistoryHasOneStepForEachTermAndPlansTheLaterOnes() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let streaming = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 11, 21), amount: "12.99"),
                .init(first: fixture.day(2026, 11, 22), last: end, amount: "15.99"),
            ])
        let history = try #require(NativeSubscriptionPriceSteps.make(plan: streaming, today: fixture.today))
        #expect(history.currency == .eur)
        #expect(history.today == fixture.today)
        #expect(history.steps.map(\.start) == [fixture.today, try fixture.day(2026, 11, 22)])
        #expect(history.steps.map(\.amount) == [try fixture.money("12.99"), try fixture.money("15.99")])
        #expect(history.steps.map(\.isPlanned) == [false, true])
    }

    // Today is 24 September 2026. The 12.99 term runs from 1 March to 21 November, the 15.99 term from 22 November
    // 2026 to 30 September 2027. The solid run stops at today and the dashed run starts there.
    @Test func thePriceLineEndsWithTheLastTermAndSplitsAtToday() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let march = try fixture.day(2026, 3, 1)
        let streaming = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 28), anchor: march, through: end,
            prices: [
                .init(first: march, last: fixture.day(2026, 11, 21), amount: "12.99"),
                .init(first: fixture.day(2026, 11, 22), last: end, amount: "15.99"),
            ], horizon: FinancialDateRange(start: march, end: end))
        let history = try #require(NativeSubscriptionPriceSteps.make(plan: streaming, today: fixture.today))
        #expect(history.end == end)
        #expect(history.recorded.map(\.day) == [march, fixture.today])
        #expect(history.recorded.map(\.amount) == [try fixture.money("12.99"), try fixture.money("12.99")])
        #expect(history.planned.map(\.day) == [fixture.today, try fixture.day(2026, 11, 22), end])
        #expect(
            history.planned.map(\.amount) == [
                try fixture.money("12.99"), try fixture.money("15.99"), try fixture.money("15.99"),
            ])
    }

    // A price line whose terms ended has no planned part: the dashed line would show a price that no longer applies.
    // The solid run ends on the last day of the last term, and a line that ends today is solid as well.
    @Test(arguments: [(8, 31), (9, 24)])
    func aPriceLineThatEndedByTodayHasNoPlannedRun(month: Int, day: Int) throws {
        let fixture = try PlanFixture()
        let march = try fixture.day(2026, 3, 1)
        let end = try fixture.day(2026, month, day)
        let streaming = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 28), anchor: march, through: end,
            prices: [
                .init(first: march, last: fixture.day(2026, 6, 30), amount: "9.99"),
                .init(first: fixture.day(2026, 7, 1), last: end, amount: "10.99"),
            ], horizon: FinancialDateRange(start: march, end: end))
        let history = try #require(NativeSubscriptionPriceSteps.make(plan: streaming, today: fixture.today))
        #expect(history.end == end)
        #expect(history.recorded.map(\.day) == [march, try fixture.day(2026, 7, 1), end])
        #expect(
            history.recorded.map(\.amount) == [
                try fixture.money("9.99"), try fixture.money("10.99"), try fixture.money("10.99"),
            ])
        #expect(history.planned.isEmpty)
    }

    @Test func aPriceLineThatOnlyStartsLaterIsPlannedFromItsFirstStep() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let november = try fixture.day(2026, 11, 22)
        let streaming = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: november, last: fixture.day(2027, 3, 31), amount: "12.99"),
                .init(first: fixture.day(2027, 4, 1), last: end, amount: "15.99"),
            ])
        let history = try #require(NativeSubscriptionPriceSteps.make(plan: streaming, today: fixture.today))
        #expect(history.recorded.isEmpty)
        #expect(history.planned.map(\.day) == [november, try fixture.day(2027, 4, 1), end])
    }

    @Test func aDayTakesTheLastStepThatStartedOnOrBeforeIt() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let streaming = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 11, 21), amount: "12.99"),
                .init(first: fixture.day(2026, 11, 22), last: end, amount: "15.99"),
            ])
        let history = try #require(NativeSubscriptionPriceSteps.make(plan: streaming, today: fixture.today))
        let old = try fixture.money("12.99")
        let new = try fixture.money("15.99")
        let before = try fixture.day(2026, 9, 23)
        let lastOld = try fixture.day(2026, 11, 21)
        let firstNew = try fixture.day(2026, 11, 22)
        let later = try fixture.day(2027, 6, 1)
        #expect(history.step(onOrBefore: before) == nil)
        #expect(history.step(onOrBefore: fixture.today)?.amount == old)
        #expect(history.step(onOrBefore: lastOld)?.amount == old)
        #expect(history.step(onOrBefore: firstNew)?.amount == new)
        #expect(history.step(onOrBefore: later)?.amount == new)
    }

    @Test func thePriceHistoryIsAbsentWithOneTermMixedCurrenciesOrAnUnknownPrice() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let middle = try fixture.day(2026, 11, 21)
        let later = try fixture.day(2026, 11, 22)
        let single = try fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end)
        #expect(NativeSubscriptionPriceSteps.make(plan: single, today: fixture.today) == nil)
        let mixed = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: middle, amount: "9.99"),
                .init(first: later, last: end, amount: "10.99", currency: .usd),
            ])
        #expect(NativeSubscriptionPriceSteps.make(plan: mixed, today: fixture.today) == nil)
        let unknown = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: middle, amount: "9.99"),
                .init(first: later, last: end, amount: nil),
            ])
        #expect(NativeSubscriptionPriceSteps.make(plan: unknown, today: fixture.today) == nil)
    }
}
