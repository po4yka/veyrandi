import Testing
import VeyrandiApplication
import VeyrandiCore

/// The facts of the Planning lead sentence come from the current period of the first expense-limit budget.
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

    @Test func anIncompleteBudgetOrNoBudgetHasNoLead() throws {
        let fixture = try NativeBudgetPaceFixture()
        let incomplete = try fixture.plan(limit: nil)
        let read = try fixture.read(incomplete, [try fixture.expense("10", 9, 5)])
        #expect(NativePlanningLead.make(read: read, today: try fixture.day(9, 24)) == nil)
    }
}
