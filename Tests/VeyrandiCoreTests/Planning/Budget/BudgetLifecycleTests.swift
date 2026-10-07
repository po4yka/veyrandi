import Testing
import VeyrandiCore

struct BudgetLifecycleTests {
    @Test func trashedPeriodOverlappingAnActiveOneIsIgnored() throws {
        var scenario = try BudgetScenario()
        let active = try scenario.addPeriod(0, 4, limit: "100")
        try scenario.addPeriod(2, 6, limit: "50", state: BudgetScenario.trashed)
        scenario.events = [try scenario.fixture.expense("30")]
        let result = try scenario.evaluate()
        #expect(result.value?.map(\.period) == [active.id])
        #expect(result.value?.first?.spending.value == (try rational("30")))
    }

    @Test func twoActiveOverlappingPeriodsStillThrow() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 4, limit: "100")
        try scenario.addPeriod(2, 6, limit: "50")
        #expect(throws: DomainValidationError.self) { try scenario.evaluate() }
    }
}
