import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

private typealias PlanFixture = NativeSubscriptionPlanFixture

struct NativeSubscriptionPlanTests {
    @Test func theWindowIsTheTwelveMonthsAfterTheMonthOfToday() throws {
        let fixture = try PlanFixture()
        let september = try NativeSubscriptionPlan.window(after: fixture.day(2026, 9, 24))
        #expect(september.start == (try fixture.day(2026, 10, 1)))
        #expect(september.end == (try fixture.day(2027, 9, 30)))
        let december = try NativeSubscriptionPlan.window(after: fixture.day(2026, 12, 31))
        #expect(december.start == (try fixture.day(2027, 1, 1)))
        #expect(december.end == (try fixture.day(2027, 12, 31)))
        let january = try NativeSubscriptionPlan.window(after: fixture.day(2027, 1, 1))
        #expect(january.start == (try fixture.day(2027, 2, 1)))
        #expect(january.end == (try fixture.day(2028, 1, 31)))
    }

    @Test func threeMonthlySubscriptionsFillTwelveEqualMonths() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
            fixture.steady("Domain renewal", .monthly(every: 1, day: 7), "23.91", through: end),
        ])
        #expect(plan.window.start == (try fixture.day(2026, 10, 1)))
        #expect(plan.window.end == end)
        #expect(plan.currency == .eur)
        #expect(plan.months.count == 12)
        #expect(plan.months.map(\.id).first == "2026-10")
        #expect(plan.months.map(\.id).last == "2027-09")
        let monthly = try fixture.money("36.89")
        #expect(plan.months.allSatisfy { $0.total == monthly })
        #expect(plan.total == (try fixture.money("442.68")))
        #expect(plan.chargeCount == 36)
        #expect(plan.peak == .sameEachMonth)
        #expect(plan.endsOn == nil)
        #expect(plan.isComplete)
        #expect(plan.radial == .available)
        let average = try #require(plan.averageMonth)
        let rounded = try MoneyCalculations.quantize(average, using: DecimalQuantization(scale: 2))
        #expect(rounded.money == monthly)
        #expect(!rounded.quantization.wasRounded)
        let october = plan.months[0].charges
        #expect(october.map(\.name) == ["Cloud storage", "Domain renewal", "Music streaming"])
        #expect(october.map(\.date.day) == [3, 7, 28])
        #expect(plan.months[0].largestCharge?.name == "Domain renewal")
    }

    @Test func rowsRankTheSubscriptionsAndTheSharesAddUpToOneHundred() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
            fixture.steady("Domain renewal", .monthly(every: 1, day: 7), "23.91", through: end),
        ])
        #expect(plan.rows.map(\.name) == ["Domain renewal", "Music streaming", "Cloud storage"])
        #expect(
            plan.rows.map(\.total) == [
                try fixture.money("286.92"), try fixture.money("119.88"), try fixture.money("35.88"),
            ])
        // 286.92 / 442.68 = 64.8 %, 119.88 / 442.68 = 27.1 %, 35.88 / 442.68 = 8.1 %: the floors add up to 99 and
        // the largest remainder (0.8) takes the missing percent.
        #expect(plan.rows.map(\.percent) == [65, 27, 8])
        #expect(plan.rows.map(\.chargeCount) == [12, 12, 12])
        let domain = try #require(plan.rows.first)
        #expect(domain.firstCharge == (try fixture.day(2026, 10, 7)))
        #expect(domain.lastCharge == (try fixture.day(2027, 9, 7)))
        let exact = try ExactRational(numerator: ExactDecimal("286.92"), denominator: ExactDecimal("442.68"))
        #expect(try domain.share?.compared(to: exact) == .orderedSame)
        #expect(domain.charges.count == 12)
        #expect(domain.priceChanges.isEmpty)
        #expect(!domain.hasGap)
    }

    @Test func theSampleMixEndsWithThePlanAndKeepsTheYearlyRenewalOnce() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 24)
        let plan = try fixture.project([
            fixture.steady(
                "Music streaming", .monthly(every: 1, day: 28), "9.99", through: end,
                anchor: fixture.day(2026, 9, 28)),
            fixture.steady(
                "Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end, anchor: fixture.day(2026, 10, 3)),
            fixture.steady(
                "Domain renewal", .yearly(every: 1, month: 10, day: 7), "23.91", through: end,
                anchor: fixture.day(2026, 10, 7)),
        ])
        #expect(plan.months[0].total == (try fixture.money("36.89")))
        #expect(plan.months[0].charges.count == 3)
        for month in plan.months[1...10] { #expect(month.total == (try fixture.money("12.98"))) }
        // The 28 September 2027 charge is after the end of the terms; the 3 September charge is not.
        let last = plan.months[11]
        #expect(last.total == (try fixture.money("2.99")))
        #expect(last.charges.map(\.date) == [try fixture.day(2027, 9, 3)])
        #expect(plan.endsOn == end)
        #expect(plan.peak == .largest(plan.months[0]))
        #expect(plan.total == (try fixture.money("169.68")))
        #expect(plan.rows.map(\.name) == ["Music streaming", "Cloud storage", "Domain renewal"])
        #expect(plan.rows.map(\.chargeCount) == [11, 12, 1])
        #expect(plan.rows.map(\.percent) == [65, 21, 14])
        #expect(plan.rows.allSatisfy { $0.endsOn == end })
        #expect(plan.rows[0].lastCharge == (try fixture.day(2027, 8, 28)))
        let average = try #require(plan.averageMonth)
        #expect(
            try MoneyCalculations.quantize(average, using: DecimalQuantization(scale: 2)).money
                == (try fixture.money("14.14")))
    }

    @Test func monthsWithTheSameLargestTotalAreTied() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady(
                "Domain renewal", .yearly(every: 1, month: 10, day: 7), "10.00", through: end,
                anchor: fixture.day(2026, 10, 7)),
            fixture.steady(
                "Insurance", .yearly(every: 1, month: 3, day: 7), "10.00", through: end,
                anchor: fixture.day(2027, 3, 7)),
        ])
        #expect(plan.peak == .tied(count: 2, amount: try fixture.money("10.00")))
        #expect(plan.months[1].charges.isEmpty)
        #expect(plan.months[1].total == (try fixture.money("0")))
        #expect(plan.chargeCount == 2)
    }

    @Test func aYearlyRenewalMakesItsMonthTheLargestAndKeepsTheExactAverage() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let yearly = try fixture.steady(
            "Domain renewal", .yearly(every: 1, month: 10, day: 7), "100.00", through: end,
            anchor: fixture.day(2026, 10, 7))
        let plan = try fixture.project([yearly])
        #expect(plan.peak == .largest(plan.months[0]))
        #expect(plan.months[0].largestCharge?.name == "Domain renewal")
        // 100.00 / 12 = 8.333...: the exact ratio stays in the projection and only the display rounds it.
        let average = try #require(plan.averageMonth)
        let rounded = try MoneyCalculations.quantize(average, using: DecimalQuantization(scale: 2))
        #expect(rounded.money == (try fixture.money("8.33")))
        #expect(rounded.quantization.wasRounded)
    }

    @Test func twoSubscriptionsLeaveTheRadialPlotUnavailable() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
        ])
        #expect(plan.radial == .needsThree(have: 2))
        #expect(plan.rows.count == 2)
        #expect(plan.total == (try fixture.money("155.76")))
    }

    @Test func aSubscriptionInAnotherCurrencyIsListedAndStaysOutOfThePlotAndTheTotal() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
            fixture.steady("Hosting", .monthly(every: 1, day: 7), "5.00", through: end, currency: .usd),
        ])
        #expect(plan.total == (try fixture.money("155.76")))
        #expect(plan.rows.map(\.name) == ["Music streaming", "Cloud storage"])
        #expect(plan.radial == .needsThree(have: 2))
        let hosting = try #require(plan.otherCurrency.first)
        #expect(plan.otherCurrency.count == 1)
        #expect(hosting.name == "Hosting")
        #expect(hosting.total == (try fixture.money("60.00", .usd)))
        #expect(hosting.chargeCount == 12)
        let reversed = try fixture.project(
            [fixture.steady("Hosting", .monthly(every: 1, day: 7), "5.00", through: end, currency: .usd)],
            currency: .usd)
        #expect(reversed.currency == .usd)
        #expect(reversed.total == (try fixture.money("60.00", .usd)))
        #expect(reversed.otherCurrency.isEmpty)
    }

    @Test func theCurrencyFallsBackToTheFirstPlanAndAnArchivedPlanIsLeftOut() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project(
            [
                fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
                fixture.steady("Old service", .monthly(every: 1, day: 3), "2.99", through: end, state: .archived),
            ], currency: nil)
        #expect(plan.currency == .eur)
        #expect(plan.rows.map(\.name) == ["Music streaming"])
        let empty = try fixture.project([], currency: nil)
        #expect(empty.currency == nil)
        #expect(empty.total == nil)
        #expect(!empty.hasPlottedCharges)
        #expect(empty.months.isEmpty)
    }

    // The first term ends on 21 November and the second starts on 22 November, so a charge on the 21st takes the old
    // price and a charge on the 22nd the new one. Day 21: 2 x 12.99 + 10 x 15.99 = 185.88. Day 22: 12.99 + 11 x
    // 15.99 = 188.88.
    @Test(arguments: [
        (28, "15.99", "188.88"), (3, "12.99", "185.88"), (21, "12.99", "185.88"), (22, "15.99", "188.88"),
    ])
    func aPriceChangeAppliesFromItsFirstDay(chargeDay: Int, november: String, total: String) throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let streaming = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: chargeDay), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 11, 21), amount: "12.99"),
                .init(first: fixture.day(2026, 11, 22), last: end, amount: "15.99"),
            ])
        let plan = try fixture.project([streaming])
        #expect(plan.months[1].charges.map(\.amount) == [try fixture.money(november)])
        let row = try #require(plan.rows.first)
        #expect(row.total == (try fixture.money(total)))
        let change = NativeSubscriptionPriceChange(
            day: try fixture.day(2026, 11, 22), oldPrice: try fixture.money("12.99"),
            newPrice: try fixture.money("15.99"))
        #expect(row.priceChanges == [change])
    }

    @Test func theHorizonEndingEarlyLeavesTheLaterMonthsWithoutCharges() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let horizon = try FinancialDateRange(start: fixture.today, end: fixture.day(2026, 12, 31))
        let music = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [.init(first: fixture.today, last: end, amount: "9.99")], horizon: horizon)
        let plan = try fixture.project([music])
        #expect(plan.endsOn == (try fixture.day(2026, 12, 31)))
        #expect(plan.months[0..<3].allSatisfy { $0.charges.count == 1 })
        #expect(plan.months[3...].allSatisfy { $0.charges.isEmpty && $0.total.isZero })
        #expect(plan.chargeCount == 3)
        #expect(plan.total == (try fixture.money("29.97")))
    }

    @Test func aMissingPriceIsAGapAndNeverAZero() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let unpriced = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [.init(first: fixture.today, last: end, amount: nil)])
        let plan = try fixture.project([unpriced])
        #expect(plan.gaps.count == 12)
        #expect(!plan.isComplete)
        #expect(plan.months.allSatisfy { $0.hasGap })
        #expect(plan.chargeCount == 0)
        let row = try #require(plan.rows.first)
        #expect(row.hasGap)
        #expect(row.percent == nil)
    }

    @Test func aDateBetweenTwoPriceTermsIsAGap() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let holed = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 10, 31), amount: "9.99"),
                .init(first: fixture.day(2026, 12, 1), last: end, amount: "9.99"),
            ])
        let plan = try fixture.project([holed])
        #expect(plan.gaps.map(\.date) == [try fixture.day(2026, 11, 28)])
        #expect(plan.months[1].hasGap)
        #expect(plan.months[1].total.isZero)
        #expect(!plan.months[2].hasGap)
        #expect(plan.chargeCount == 11)
    }

    @Test func thePlanEndsOnlyWhenEverySubscriptionDoes() throws {
        let fixture = try PlanFixture()
        let early = try fixture.day(2026, 12, 31)
        let plan = try fixture.project([
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: early),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: fixture.day(2027, 9, 30)),
        ])
        #expect(plan.endsOn == nil)
        let music = try #require(plan.rows.first { $0.name == "Music streaming" })
        #expect(music.endsOn == early)
        #expect(music.chargeCount == 3)
        let cloud = try #require(plan.rows.first { $0.name == "Cloud storage" })
        #expect(cloud.endsOn == nil)
        #expect(cloud.chargeCount == 12)
    }

    @Test func aSubscriptionThatEndedBeforeTheWindowHasNoRowAndNoCharge() throws {
        let fixture = try PlanFixture()
        let ended = try fixture.day(2026, 9, 15)
        let started = try fixture.day(2026, 1, 1)
        let old = try fixture.plan(
            "Old service", .monthly(every: 1, day: 28), anchor: started, through: ended,
            prices: [.init(first: started, last: ended, amount: "9.99")],
            horizon: FinancialDateRange(start: started, end: ended))
        let plan = try fixture.project([old])
        #expect(plan.currency == .eur)
        #expect(plan.months.count == 12)
        #expect(plan.rows.isEmpty)
        #expect(plan.chargeCount == 0)
        #expect(plan.total == (try fixture.money("0")))
        #expect(plan.peak == nil)
        #expect(plan.isComplete)
    }

    @Test func aPausedMonthCostsNothingAndIsNotAGap() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let paused = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [.init(first: fixture.today, last: end, amount: "9.99")],
            pauses: [FinancialDateRange(start: fixture.day(2026, 11, 1), end: fixture.day(2026, 11, 30))])
        let plan = try fixture.project([paused])
        #expect(plan.months[1].charges.isEmpty)
        #expect(plan.months[1].total.isZero)
        #expect(!plan.months[1].hasGap)
        #expect(plan.chargeCount == 11)
        #expect(plan.isComplete)
        let row = try #require(plan.rows.first)
        #expect(row.total == (try fixture.money("109.89")))
    }

    @Test func chargesAgreeWithTheSubscriptionCostEngine() throws {
        let fixture = try PlanFixture()
        let first = try fixture.day(2026, 10, 1)
        let end = try fixture.day(2027, 9, 30)
        let window = try FinancialDateRange(start: first, end: end)
        let monthly = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: first, through: end,
            prices: [.init(first: first, last: end, amount: "9.99")], horizon: window)
        let yearly = try fixture.plan(
            "Domain renewal", .yearly(every: 1, month: 10, day: 7), anchor: first, through: end,
            prices: [.init(first: first, last: end, amount: "23.91")], horizon: window)
        let plan = try fixture.project([monthly, yearly])
        let read = try fixture.read(LedgerBook(spaceID: fixture.space))
        for source in [monthly, yearly] {
            let result = try NativeSubscriptionPreparation.evaluate(source, read: read, cutoff: first)
            let value = try #require(result.value)
            let row = try #require(plan.rows.first { $0.subscriptionID == source.subscription.id })
            #expect(value.scheduledDates == row.charges.map(\.date))
            let scheduled = try #require(value.scheduled.target)
            #expect(try MoneyCalculations.quantize(scheduled, using: DecimalQuantization(scale: 2)).money == row.total)
        }
    }

    // Music streaming costs 12 x 9.99 = 119.88, Cloud storage 12 x 2.99 = 35.88, and the free tier 0, so the total is
    // 155.76. 119.88 / 155.76 = 76.97 percent and 35.88 / 155.76 = 23.03 percent: the floors add up to 99 and the
    // largest remainder (0.97) takes the missing percent.
    @Test func aFreeSubscriptionNextToPaidOnesHasAZeroShareAndTheSharesAddUpToOneHundred() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady("Free tier", .monthly(every: 1, day: 7), "0.00", through: end),
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
        ])
        #expect(plan.rows.map(\.name) == ["Music streaming", "Cloud storage", "Free tier"])
        #expect(plan.rows.map(\.percent) == [77, 23, 0])
        #expect(plan.rows.compactMap(\.percent).reduce(0, +) == 100)
        let free = try #require(plan.rows.last)
        #expect(free.chargeCount == 12)
        #expect(free.total.isZero)
        #expect(try free.share?.compared(to: .zero) == .orderedSame)
        #expect(plan.total == (try fixture.money("155.76")))
    }

    @Test func subscriptionsWithTheSameTotalAreOrderedByName() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady("Beta", .monthly(every: 1, day: 7), "5.00", through: end),
            fixture.steady("Alpha", .monthly(every: 1, day: 3), "5.00", through: end),
        ])
        // Both cost 60.00 in 12 months, each is half of 120.00.
        #expect(plan.rows.map(\.name) == ["Alpha", "Beta"])
        #expect(plan.rows.map(\.percent) == [50, 50])
    }

    @Test func aSubscriptionWithoutAnyPriceHasNoShareWhileThePricedOnesKeepTheirs() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let unpriced = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [.init(first: fixture.today, last: end, amount: nil)])
        let plan = try fixture.project([
            unpriced, fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
        ])
        let music = try #require(plan.rows.first { $0.name == "Music streaming" })
        let cloud = try #require(plan.rows.first { $0.name == "Cloud storage" })
        // An unknown price is not a zero share: the row has no percent and no ratio.
        #expect(music.hasGap)
        #expect(music.percent == nil)
        #expect(music.share == nil)
        #expect(cloud.percent == 100)
        #expect(!plan.isComplete)
    }

    @Test func aFreeSubscriptionIsAValidZeroWithAZeroShareAndNoPercent() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let free = try fixture.steady("Free tier", .monthly(every: 1, day: 28), "0.00", through: end)
        let plan = try fixture.project([free])
        let row = try #require(plan.rows.first)
        // A price of zero is known, so the row has a share of zero (a plain track); a missing price has no share.
        #expect(row.chargeCount == 12)
        #expect(!row.hasGap)
        #expect(row.total.isZero)
        #expect(try row.share?.compared(to: .zero) == .orderedSame)
        // A whole percent of a zero total does not exist.
        #expect(row.percent == nil)
        #expect(plan.isComplete)
        #expect(plan.peak == nil)
    }

    @Test func priceTermsThatEndBeforeTheScheduleEndThePlanThere() throws {
        let fixture = try PlanFixture()
        let music = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today,
            through: fixture.day(2027, 9, 30),
            prices: [.init(first: fixture.today, last: fixture.day(2026, 12, 31), amount: "9.99")])
        let plan = try fixture.project([music])
        // October, November, and December charge; nothing follows the last price term, and that is not a gap.
        #expect(plan.endsOn == (try fixture.day(2026, 12, 31)))
        #expect(plan.chargeCount == 3)
        #expect(plan.isComplete)
        #expect(plan.months[3...].allSatisfy { $0.charges.isEmpty })
    }
}
