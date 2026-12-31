import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningLeadTests {
    @Test func theLeadGivesTheSpendingTheLimitAndTheDaysAfterToday() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("48.30", 9, 2), try fixture.expense("20", 9, 20)])
        let lead = try #require(NativePlanningLead.make(read: read, today: try fixture.day(9, 24)))
        #expect(lead.budgetID == plan.budget.id)
        #expect(lead.spent.money == (try fixture.eur("68.30")))
        #expect(lead.limit.money == (try fixture.eur("400")))
        #expect(lead.through == (try fixture.day(9, 24)))
        #expect(lead.daysLeft == 6)
        #expect(NativePlanningLead.make(read: read, today: try fixture.day(9, 30))?.daysLeft == 0)
    }

    @Test func theLeadCarriesTheRemainingAmountAndThePaceOfItsPeriod() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("48.30", 9, 2), try fixture.expense("20", 9, 20)])
        let lead = try #require(NativePlanningLead.make(read: read, today: try fixture.day(9, 24)))
        #expect(lead.remaining?.money == (try fixture.eur("331.70")))
        #expect(lead.pace.state == .ready)
        #expect(lead.pace.days.last?.cumulativeFigure.money == (try fixture.eur("68.30")))
        #expect(lead.pace.even?.line.isEmpty == false)
    }

    @Test func theLeadSharesWhatIsLeftAmongTheDaysFromTodayToTheEnd() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("48.30", 9, 2), try fixture.expense("20", 9, 20)])
        let lead = try #require(NativePlanningLead.make(read: read, today: try fixture.day(9, 24)))
        #expect(lead.perDay?.money == (try fixture.eur("47.39")), "331.70 over the 7 days from 24 to 30 September.")
        #expect(lead.perDay?.isEstimated == true, "47.3857 is rounded to 47.39.")
        let last = try #require(NativePlanningLead.make(read: read, today: try fixture.day(9, 30)))
        #expect(last.perDay?.money == (try fixture.eur("331.70")))
        #expect(last.perDay?.isEstimated == false)
        let over = try fixture.read(plan, [try fixture.expense("430", 9, 2)])
        #expect(NativePlanningLead.make(read: over, today: try fixture.day(9, 24))?.perDay == nil)
    }

    @Test func aBudgetThatIsOverHasNoRemainingAmount() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "400")
        let read = try fixture.read(plan, [try fixture.expense("430", 9, 2)])
        let lead = try #require(NativePlanningLead.make(read: read, today: try fixture.day(9, 24)))
        #expect(lead.remaining == nil, "The hero reads Over with the positive amount.")
        #expect(lead.pace.overBy?.money == (try fixture.eur("30")))
    }

    @Test func anIncompleteBudgetOrNoBudgetHasNoLead() throws {
        let fixture = try NativeBudgetPaceFixture()
        let incomplete = try fixture.plan(limit: nil)
        let read = try fixture.read(incomplete, [try fixture.expense("10", 9, 5)])
        #expect(NativePlanningLead.make(read: read, today: try fixture.day(9, 24)) == nil)
    }
}
