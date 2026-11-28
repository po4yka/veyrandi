import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetPaceForeignPeriodTests {
    @Test func aPeriodOfAnotherBudgetIsRefused() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "300")
        let other = try fixture.plan(limit: "100")
        let foreign = try fixture.period(other, 9)
        let read = try fixture.read(plan, [], others: [other])
        #expect(throws: DomainValidationError.missingReference("budget period")) {
            try NativeBudgetPace.make(plan: plan, period: foreign, read: read, today: fixture.day(9, 10))
        }
    }

    @Test func eachDayOfThePaceIsIdentifiedByItsDate() throws {
        let fixture = try NativeBudgetPaceFixture()
        let plan = try fixture.plan(limit: "300")
        let read = try fixture.read(plan, [fixture.expense("20", 9, 3)])
        let pace = try NativeBudgetPace.make(
            plan: plan, period: fixture.period(plan, 9), read: read, today: fixture.day(9, 5))
        #expect(pace.state == .ready)
        #expect(pace.days.map(\.id) == pace.days.map(\.day))
        #expect(pace.days.count == 5)
    }
}
