import Testing
import VeyrandiApplication
import VeyrandiCore

/// The branches of the pace projection that the main scenarios do not reach. Every expected value is calculated by
/// hand from the amounts of the test. Fixture: `NativeBudgetPaceFixture`, limit EUR 400.00, today 24 September 2026
/// unless a test says otherwise.
struct NativeBudgetPaceBranchTests {
    private func makePace(
        _ fixture: NativeBudgetPaceFixture, plan: BudgetPlan, events: [LedgerEvent], today: (Int, Int) = (9, 24)
    ) throws -> NativeBudgetPace {
        try NativeBudgetPace.make(
            plan: plan, period: try fixture.period(plan, 9), read: try fixture.read(plan, events),
            today: try fixture.day(today.0, today.1))
    }

    /// 450 on the 2nd crosses the limit (a rise from 400 to 450), 30 on the 12th lifts the line from 450 to 480 while
    /// it stays over, and the open part ends on today. The level between the changes adds no corner.
    @Test func aRiseWhileOverAddsACornerAtTheNewLevelAndTheLastDayEndsThePart() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let pace = try makePace(
            fixture, plan: plan, events: [fixture.expense("450", 9, 2), fixture.expense("30", 9, 12)])
        #expect(pace.spent?.money == (try fixture.eur("480.00")))
        #expect(pace.overBy?.money == (try fixture.eur("80.00")))
        let run = try #require(pace.overRuns.first)
        #expect(pace.overRuns.count == 1)
        let days = try [2, 2, 12, 12, 24].map { try fixture.day(9, $0) }
        #expect(run.map(\.day) == days)
        #expect(run.map(\.value) == [400, 450, 450, 480, 480])
    }

    /// With no day before it, a first day over has no rise from the limit: the part starts at the level.
    @Test func aFirstDayOverStartsThePartAtTheLevel() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let pace = try makePace(fixture, plan: plan, events: [fixture.expense("450", 9, 1)], today: (9, 5))
        let run = try #require(pace.overRuns.first)
        #expect(pace.overRuns.count == 1)
        #expect(run.map(\.day) == (try [1, 5].map { try fixture.day(9, $0) }))
        #expect(run.map(\.value) == [450, 450])
    }

    /// 450 on the 2nd (over), a refund of 100 on the 5th (350, under), 100 on the 9th (450, over again), today the
    /// 12th: the first part ends at the limit on the 5th and a second part starts at the limit on the 9th.
    @Test func aSecondCrossingAfterADropBackStartsASecondPart() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let events = [
            try fixture.expense("450", 9, 2), try fixture.expense("100", 9, 5, purpose: .refund),
            try fixture.expense("100", 9, 9),
        ]
        let pace = try makePace(fixture, plan: plan, events: events, today: (9, 12))
        #expect(pace.isOver)
        #expect(pace.spent?.money == (try fixture.eur("450.00")))
        #expect(pace.overBy?.money == (try fixture.eur("50.00")))
        #expect(pace.overRuns.count == 2)
        #expect(pace.overRuns[0].map(\.day) == (try [2, 2, 5, 5].map { try fixture.day(9, $0) }))
        #expect(pace.overRuns[0].map(\.value) == [400, 450, 450, 400])
        #expect(pace.overRuns[1].map(\.day) == (try [9, 9, 12].map { try fixture.day(9, $0) }))
        #expect(pace.overRuns[1].map(\.value) == [400, 450, 450])
    }

    /// A USD expense has no rate on a EUR budget, so the period is incomplete: no rows and no figures.
    @Test func aForeignExpenseWithoutARateMakesThePaceAndTheBarIncomplete() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let events = [try fixture.expense("48.30", 9, 2), try fixture.dollarExpense("20.00", 9, 3)]
        let pace = try makePace(fixture, plan: plan, events: events)
        #expect(pace.state == .incomplete)
        #expect(pace.days.isEmpty)
        #expect(pace.spent == nil)
        #expect(pace.limit == nil)
        #expect(pace.overRuns.isEmpty)
        let bar = try fixture.bar(plan: plan, events: events)
        #expect(bar.status == .incomplete)
        #expect(bar.spent == nil)
        #expect(bar.remaining == nil)
    }

    /// A budget in the trash has no calculation: the pace is unavailable and the rows list no bar for it.
    @Test func anInactiveBudgetHasNoChartAndNoBar() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.inactivePlan(limit: "400")
        let read = try fixture.read(plan, [])
        let pace = try NativeBudgetPace.make(
            plan: plan, period: try #require(plan.periods.first), read: read, today: try fixture.day(9, 24))
        #expect(pace.state == .unavailable)
        #expect(pace.days.isEmpty)
        #expect(pace.spent == nil)
        #expect(NativeBudgetBarShares.rows(read: read, today: try fixture.day(9, 24)).isEmpty)
    }

    /// An expense on 28 September is after today (24 September): the series has 24 rows, each without spending
    /// except 3 September, and the total is the EUR 10.00 of that day.
    @Test func aRecordAfterTodayIsNotInTheRowsOrTheTotal() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let events = [try fixture.expense("10.00", 9, 3), try fixture.expense("75.20", 9, 28)]
        let pace = try makePace(fixture, plan: plan, events: events)
        let late = try fixture.day(9, 28)
        #expect(pace.days.count == 24)
        #expect(!pace.days.contains { $0.day == late })
        let spending = try pace.days.filter { !$0.spending.value.isZero }.map { try fixture.money($0.spending) }
        #expect(spending == [try fixture.eur("10.00")])
        #expect(pace.spent?.money == (try fixture.eur("10.00")))
        #expect(pace.remaining?.money == (try fixture.eur("390.00")))
        #expect(!pace.isOver)
    }
}
