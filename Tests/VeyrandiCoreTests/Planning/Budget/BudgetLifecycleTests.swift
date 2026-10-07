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

    @Test func archivedIncludeRuleStillRestrictsSpending() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        let other = try scenario.addUnit()
        scenario.events = [try scenario.fixture.expense("40"), try scenario.event(.expense, "25", unit: other)]
        let account = ScopedReference<Account>(spaceID: scenario.fixture.metadata.spaceID, id: other.account.id)
        var selection = BudgetCalculationSelection()
        selection.rules = [try scenario.rule(state: .archived, .init(accounts: [account]))]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("25")))
    }

    @Test func trashedRulesHaveNoEffect() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        scenario.events = [try scenario.fixture.expense("40")]
        let none = ScopedReference<Account>(spaceID: scenario.fixture.metadata.spaceID, id: EntityID())
        var selection = BudgetCalculationSelection()
        selection.rules = [
            try scenario.rule(state: BudgetScenario.trashed, .init(excluded: true)),
            try scenario.rule(state: BudgetScenario.trashed, .init(accounts: [none])),
        ]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("40")))
    }
}
