import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

private typealias PlanFixture = NativeSubscriptionPlanFixture

struct NativeSubscriptionCostViewsTests {
    private func sampleMix(_ fixture: PlanFixture) throws -> NativeSubscriptionPlan {
        let end = try fixture.day(2027, 9, 30)
        return try fixture.project([
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
            fixture.steady(
                "Domain renewal", .yearly(every: 1, month: 10, day: 7), "23.91", through: end,
                anchor: fixture.day(2026, 10, 7)),
        ])
    }

    private func threeMonthly(_ fixture: PlanFixture) throws -> NativeSubscriptionPlan {
        let end = try fixture.day(2027, 9, 30)
        return try fixture.project([
            fixture.steady("Music streaming", .monthly(every: 1, day: 28), "9.99", through: end),
            fixture.steady("Cloud storage", .monthly(every: 1, day: 3), "2.99", through: end),
            fixture.steady("Domain renewal", .monthly(every: 1, day: 7), "23.91", through: end),
        ])
    }

    private func unpriced(_ fixture: PlanFixture) throws -> NativeSubscriptionPlan {
        let end = try fixture.day(2027, 9, 30)
        let music = try fixture.plan(
            "Music streaming", .monthly(every: 1, day: 28), anchor: fixture.today, through: end,
            prices: [.init(first: fixture.today, last: end, amount: nil)])
        return try fixture.project([music])
    }

    @Test func octoberIsBoldAndShowsThreeDotsOfWhichOneIsLarge() throws {
        let fixture = try PlanFixture()
        let calendar = try #require(try NativeSubscriptionCalendar.make(plan: sampleMix(fixture)))
        #expect(calendar.tiles.count == 12)
        #expect(calendar.largestCharge == (try fixture.money("23.91")))
        let october = calendar.tiles[0]
        #expect(october.id == "2026-10")
        #expect(october.wholeAmount == (try fixture.money("37")))
        #expect(october.month.total == (try fixture.money("36.89")))
        #expect(october.isBold)
        #expect(
            october.dots.map(\.charge.amount) == [
                try fixture.money("2.99"), try fixture.money("23.91"), try fixture.money("9.99"),
            ])
        #expect(october.dots.map(\.isLarge) == [false, true, false])
    }

    @Test func theOtherMonthsAreNotBoldAndRoundTheirTotalToThirteen() throws {
        let fixture = try PlanFixture()
        let calendar = try #require(try NativeSubscriptionCalendar.make(plan: sampleMix(fixture)))
        for tile in calendar.tiles[1...] {
            #expect(!tile.isBold)
            #expect(tile.wholeAmount == (try fixture.money("13")))
            #expect(tile.dots.count == 2)
            #expect(tile.dots.allSatisfy { !$0.isLarge })
        }
        #expect(calendar.tiles.map(\.id).last == "2027-09")
    }

    @Test func equalMonthsAreNeverBold() throws {
        let fixture = try PlanFixture()
        let calendar = try #require(try NativeSubscriptionCalendar.make(plan: threeMonthly(fixture)))
        let thirtySeven = try fixture.money("37")
        #expect(calendar.tiles.allSatisfy { !$0.isBold })
        #expect(calendar.tiles.allSatisfy { $0.wholeAmount == thirtySeven })
        #expect(calendar.tiles[3].dots.map(\.isLarge) == [false, true, false])
    }

    @Test func aChargeAtExactlySixtyPercentOfTheLargestIsLarge() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady("Large", .monthly(every: 1, day: 5), "10.00", through: end),
            fixture.steady("Edge", .monthly(every: 1, day: 10), "6.00", through: end),
            fixture.steady("Small", .monthly(every: 1, day: 15), "5.99", through: end),
        ])
        let calendar = try #require(try NativeSubscriptionCalendar.make(plan: plan))
        #expect(calendar.tiles[0].dots.map(\.isLarge) == [true, true, false])
    }

    @Test func aPlanOfFreeChargesHasNoLargeDotAndNoBoldMonth() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let free = try fixture.project([
            fixture.steady("Free tier", .monthly(every: 1, day: 5), "0.00", through: end),
            fixture.steady("Trial", .monthly(every: 1, day: 10), "0.00", through: end),
        ])
        let calendar = try #require(try NativeSubscriptionCalendar.make(plan: free))
        #expect(calendar.largestCharge.isZero)
        #expect(calendar.tiles.allSatisfy { $0.dots.count == 2 })
        #expect(calendar.tiles.allSatisfy { $0.dots.allSatisfy { !$0.isLarge } })
        #expect(calendar.tiles.allSatisfy { !$0.isBold })
    }

    @Test func halfAUnitRoundsToTheEvenWholeAmount() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let plan = try fixture.project([
            fixture.steady(
                "Even", .yearly(every: 1, month: 10, day: 7), "2.50", through: end, anchor: fixture.day(2026, 10, 7)),
            fixture.steady(
                "Odd", .yearly(every: 1, month: 11, day: 7), "3.50", through: end, anchor: fixture.day(2026, 11, 7)),
        ])
        let calendar = try #require(try NativeSubscriptionCalendar.make(plan: plan))
        #expect(calendar.tiles[0].wholeAmount == (try fixture.money("2")))
        #expect(calendar.tiles[1].wholeAmount == (try fixture.money("4")))
        #expect(calendar.tiles[2].wholeAmount == (try fixture.money("0")))
        #expect(calendar.tiles[2].dots.isEmpty)
    }

    @Test func noViewExistsForAnIncompleteOrEmptyPlan() throws {
        let fixture = try PlanFixture()
        let incomplete = try unpriced(fixture)
        #expect(!incomplete.isComplete)
        #expect(try NativeSubscriptionCalendar.make(plan: incomplete) == nil)
        #expect(try NativeSubscriptionStream.make(plan: incomplete) == nil)
        #expect(try NativeSubscriptionWhatIf.make(plan: incomplete, excluding: []) == nil)
        let empty = try fixture.project([])
        #expect(try NativeSubscriptionCalendar.make(plan: empty) == nil)
        #expect(try NativeSubscriptionStream.make(plan: empty) == nil)
        #expect(try NativeSubscriptionWhatIf.make(plan: empty, excluding: []) == nil)
    }

    @Test func eachStreamRowSpansItsFirstToItsLastChargeWithADotForEachCharge() throws {
        let fixture = try PlanFixture()
        let stream = try #require(try NativeSubscriptionStream.make(plan: sampleMix(fixture)))
        #expect(stream.rows.map(\.name) == ["Music streaming", "Cloud storage", "Domain renewal"])
        let music = stream.rows[0]
        #expect(music.first == (try fixture.day(2026, 10, 28)))
        #expect(music.last == (try fixture.day(2027, 9, 28)))
        #expect(music.charges.count == 12)
        #expect(music.priceChanges.isEmpty)
        let cloud = stream.rows[1]
        #expect(cloud.first == (try fixture.day(2026, 10, 3)))
        #expect(cloud.last == (try fixture.day(2027, 9, 3)))
        let domain = stream.rows[2]
        #expect(domain.first == (try fixture.day(2026, 10, 7)))
        #expect(domain.last == domain.first)
        #expect(domain.charges.count == 1)
        #expect(
            stream.window == (try FinancialDateRange(start: fixture.day(2026, 10, 1), end: fixture.day(2027, 9, 30))))
    }

    @Test func theAxisLabelsEveryThirdMonth() throws {
        let fixture = try PlanFixture()
        let stream = try #require(try NativeSubscriptionStream.make(plan: sampleMix(fixture)))
        #expect(
            stream.axisMonths == [
                try fixture.day(2026, 10, 1), try fixture.day(2027, 1, 1), try fixture.day(2027, 4, 1),
                try fixture.day(2027, 7, 1),
            ])
    }

    @Test(arguments: [("12.99", "15.99", false), ("15.99", "12.99", true)])
    func aPriceChangeIsOneMarkWithTheNewPriceAndItsDirection(before: String, after: String, falls: Bool) throws {
        let direction: NativeSubscriptionStreamMark.Direction = falls ? .decrease : .increase
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let streaming = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 22), anchor: fixture.today, through: end,
            prices: [
                .init(first: fixture.today, last: fixture.day(2026, 11, 21), amount: before),
                .init(first: fixture.day(2026, 11, 22), last: end, amount: after),
            ])
        let stream = try #require(try NativeSubscriptionStream.make(plan: fixture.project([streaming])))
        let row = try #require(stream.rows.first)
        let mark = NativeSubscriptionStreamMark(
            day: try fixture.day(2026, 11, 22), price: try fixture.money(after), direction: direction)
        #expect(row.priceChanges == [mark])
        #expect(row.charges.count == 12)
    }

    @Test func leavingOutMusicStreamingSavesItsTwelveMonths() throws {
        let fixture = try PlanFixture()
        let plan = try threeMonthly(fixture)
        let music = try #require(plan.rows.first { $0.name == "Music streaming" })
        let result = try #require(try NativeSubscriptionWhatIf.make(plan: plan, excluding: [music.subscriptionID]))
        #expect(result.current == (try fixture.money("442.68")))
        #expect(result.saving == (try fixture.money("119.88")))
        #expect(result.remaining == (try fixture.money("322.80")))
        #expect(result.isActive)
        let month = try MoneyCalculations.quantize(result.savingPerMonth, using: DecimalQuantization(scale: 2))
        #expect(month.money == (try fixture.money("9.99")))
        #expect(!month.quantization.wasRounded)
        let share = try #require(result.remainingShare)
        let exact = try ExactRational(numerator: ExactDecimal("322.80"), denominator: ExactDecimal("442.68"))
        #expect(try share.compared(to: exact) == .orderedSame)
    }

    @Test func leavingOutEverythingLeavesAnEmptyPlanAndTheFullSaving() throws {
        let fixture = try PlanFixture()
        let plan = try threeMonthly(fixture)
        let result = try #require(try NativeSubscriptionWhatIf.make(plan: plan, excluding: Set(plan.rows.map(\.id))))
        #expect(result.remaining == (try fixture.money("0")))
        #expect(result.saving == (try fixture.money("442.68")))
        let month = try MoneyCalculations.quantize(result.savingPerMonth, using: DecimalQuantization(scale: 2))
        #expect(month.money == (try fixture.money("36.89")))
        let share = try #require(result.remainingShare)
        #expect(share.isZero)
    }

    @Test func leavingOutNothingChangesNothing() throws {
        let fixture = try PlanFixture()
        let plan = try threeMonthly(fixture)
        let none = try #require(try NativeSubscriptionWhatIf.make(plan: plan, excluding: []))
        #expect(!none.isActive)
        #expect(none.saving == (try fixture.money("0")))
        #expect(none.remaining == none.current)
        let whole = try #require(none.remainingShare)
        #expect(try whole.compared(to: .one) == .orderedSame)
        let stranger = try #require(
            try NativeSubscriptionWhatIf.make(plan: plan, excluding: [EntityID<Subscription>()]))
        #expect(stranger == none)
    }

    @Test func aFreePlanHasNoBarWidth() throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let free = try fixture.project([fixture.steady("Free tier", .monthly(every: 1, day: 5), "0.00", through: end)])
        let result = try #require(try NativeSubscriptionWhatIf.make(plan: free, excluding: []))
        #expect(result.current.isZero)
        #expect(result.remainingShare == nil)
    }

    @Test func theAverageMonthOfARowIsItsTwelveMonthTotalOverTwelve() throws {
        let fixture = try PlanFixture()
        let plan = try threeMonthly(fixture)
        let domain = try #require(plan.rows.first)
        let average = try #require(domain.averageMonth)
        let exact = try MoneyCalculations.quantize(average, using: DecimalQuantization(scale: 2))
        #expect(exact.money == (try fixture.money("23.91")))
        #expect(!exact.quantization.wasRounded)
    }

    @Test(arguments: [
        ("100.00", "8.33", true), ("0.18", "0.02", true), ("0.30", "0.02", true), ("1.20", "0.10", false),
    ])
    func theAverageMonthRoundsHalfEvenAtTheCurrencyScale(
        total: String, rounded: String, wasRounded: Bool
    ) throws {
        let fixture = try PlanFixture()
        let end = try fixture.day(2027, 9, 30)
        let yearly = try fixture.steady(
            "Yearly", .yearly(every: 1, month: 10, day: 7), total, through: end, anchor: fixture.day(2026, 10, 7))
        let plan = try fixture.project([yearly])
        let average = try #require(plan.rows.first?.averageMonth)
        let result = try MoneyCalculations.quantize(average, using: DecimalQuantization(scale: 2))
        #expect(result.money == (try fixture.money(rounded)))
        #expect(result.quantization.wasRounded == wasRounded)
    }
}
