import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeSubscriptionReviewGapTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    @Test func theReviewModelOfAnEmptyBookIsEmptyAndTheCompanionAgrees() throws {
        let book = try engine.expenses([])
        let model = try NativeSubscriptionReviewModel(book: book, today: fixture.today)
        let companion = try #require(NativeSubscriptionReviewModel.ifAvailable(book: book, today: fixture.today))
        #expect(model.usages.isEmpty && model.checks.isEmpty && model.lanes.isEmpty)
        #expect(model.couldSaveTotals.isEmpty && model.usages.question(after: nil) == nil)
        #expect(companion.usages.count == model.usages.count)
        #expect(companion.exposure.count == model.exposure.count)
        #expect(companion.lanes.count == model.lanes.count)
    }

    func review(_ plans: [SubscriptionPlan]) throws -> NativeSubscriptionReviewModel {
        try NativeSubscriptionReviewModel(plans: plans, accounts: [], checks: [], today: fixture.today)
    }

    @Test func aNoMovesTheYearlyCostIntoTheSavingsOfItsCurrency() throws {
        let gel = try Currency(code: "GEL")
        let music = try engine.monthly("Music", "9.99")
        let video = try engine.monthly("Video", "12.99")
        let transit = try engine.monthly("Transit", "30.00", currency: gel)
        let open = try review([music, video, transit])
        #expect(open.answered == 0 && open.couldSave.isEmpty)
        #expect(open.couldSaveTotals == [try fixture.money("0")])
        let unused = try SubscriptionProfile(usage: .init(inUse: false, day: fixture.today))
        let half = try review([engine.with(music, profile: unused), video])
        #expect(half.answered == 1 && half.usages.count == 2)
        #expect(half.couldSaveTotals == [try fixture.money("119.88")])
        #expect(half.usages.question(after: music.subscription.id)?.id == video.subscription.id)
        let closed = try review([music, video, transit].map { try engine.with($0, profile: unused) })
        #expect(closed.answered == 3 && closed.usages.question(after: nil) == nil && closed.nextQuestion == nil)
        #expect(closed.couldSaveTotals == [try fixture.money("275.76"), try Money("360.00", currency: gel)])
        #expect(closed.couldSave.map(\.chargesPerYear) == [12, 12, 12])
    }

    @Test func anUnusedSubscriptionWithNoPriceGivesNoZeroTotal() throws {
        let end = try fixture.day(2027, 8, 31)
        let unused = try SubscriptionProfile(usage: .init(inUse: false, day: fixture.today))
        let gym = try fixture.plan(
            "Gym", .monthly(every: 1, day: 22), anchor: fixture.day(2026, 10, 22), through: end,
            prices: [.init(first: fixture.today, last: end, amount: nil)])
        let model = try review([engine.monthly("Music", "9.99"), engine.with(gym, profile: unused)])
        #expect(model.couldSave.map(\.yearly) == [nil])
        #expect(model.couldSaveTotals.isEmpty)
    }

    @Test(arguments: [
        (RecurrenceSchedule.interval(days: 7), 52), (.yearly(every: 1, month: 11, day: 15), 1),
        (.yearly(every: 2, month: 11, day: 15), 1),
    ])
    func aSubscriptionHasTheChargesOfAnAverageYear(_ schedule: RecurrenceSchedule, charges: Int) throws {
        let plan = try fixture.plan(
            "Domain", schedule, anchor: fixture.day(2026, 11, 15), through: fixture.day(2028, 12, 31),
            prices: [.init(first: fixture.today, last: fixture.day(2028, 12, 31), amount: "99.00")])
        #expect(try review([plan]).usages.map(\.cost.chargesPerYear) == [charges])
    }

    @Test func theNextOpenQuestionFollowsTheAnsweredOneAndWrapsAround() throws {
        let used = try SubscriptionProfile(usage: .init(inUse: true, day: fixture.today.adding(days: -80)))
        let first = try engine.monthly("A", "1.00")
        let second = try engine.with(try engine.monthly("B", "1.00"), profile: used)
        let third = try engine.monthly("C", "1.00")
        let model = try review([first, second, third])
        #expect(model.usages.map(\.answer) == [.open, .inUse, .open])
        #expect(model.usages.question(after: nil)?.id == first.subscription.id)
        #expect(model.usages.question(after: first.subscription.id)?.id == third.subscription.id)
        #expect(model.usages.question(after: third.subscription.id)?.id == first.subscription.id)
        #expect(model.nextQuestion == (try fixture.today.adding(days: 11)))
    }

    @Test func eachSubscriptionHasOneLaneWithItsChargesRemindersAndDecisions() throws {
        let music = try engine.monthly("Music", "9.99", day: 26)
        let suite = try fixture.steady(
            "Suite", .yearly(every: 1, month: 11, day: 15), "99.00", through: fixture.day(2027, 9, 30),
            anchor: fixture.day(2026, 11, 15))
        let lanes = try review([music, suite]).lanes
        #expect(lanes.map(\.name) == ["Suite", "Music"])
        #expect(lanes.map(\.decisions.count) == [1, 0])
        #expect(lanes.last?.charges == [try fixture.day(2026, 9, 26), try fixture.day(2026, 10, 26)])
        #expect(lanes.last?.reminders == [try fixture.day(2026, 9, 25), try fixture.day(2026, 10, 25)])
    }

    @Test func theCostCalculationOfAPlanMatchesTheThrowingFunction() throws {
        let read = try fixture.read(engine.expenses([]))
        let plan = try engine.monthly("Music", "9.99")
        let expected = try NativeSubscriptionPreparation.evaluate(plan, read: read, cutoff: fixture.today)
        let result = try #require(
            NativeSubscriptionPreparation.calculationIfAvailable(plan, read: read, cutoff: fixture.today))
        #expect(result.value?.scheduledDates == expected.value?.scheduledDates)
        #expect(result.value?.scheduledDates.isEmpty == false)
    }
}
