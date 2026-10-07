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

    @Test func trashedCashPeriodWithALimitDoesNotFailValidation() throws {
        var scenario = try BudgetScenario(mode: .cashAssignment)
        let active = try scenario.addPeriod(0, 4)
        try scenario.addPeriod(
            10, 14, limit: "50", rollover: BudgetRollover(mode: .signed), state: BudgetScenario.trashed)
        let result = try scenario.evaluate()
        #expect(result.value?.map(\.period) == [active.id])
    }

    @Test func effectiveCashPeriodWithALimitStillThrows() throws {
        var scenario = try BudgetScenario(mode: .cashAssignment)
        try scenario.addPeriod(0, 4, limit: "50")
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

    @Test func closedPeriodWithoutABasisIsAGapAndHasNoClosedSpending() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500", closed: true)
        scenario.events = [try scenario.fixture.expense("40")]
        let result = try scenario.evaluate()
        let row = try #require(result.value?.first)
        #expect(row.closedSpending == nil)
        #expect(row.closedDivergence == nil)
        #expect(!row.isComplete)
        #expect(result.gaps.contains { $0.hasPrefix("budget closed basis missing") })
    }

    @Test func closedBasisForAnOpenPeriodIsRejected() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 0, limit: "500")
        var retained = BudgetRetainedBasis()
        retained.closedBases[period.id] = MoneyCalculations.quantity(try Money("40", currency: .usd))
        #expect(throws: DomainValidationError.self) { try scenario.evaluate(retained: retained) }
    }

    @Test func closedPeriodWithABasisReportsDivergence() throws {
        var scenario = try BudgetScenario()
        let period = try scenario.addPeriod(0, 0, limit: "500", closed: true)
        scenario.events = [try scenario.fixture.expense("40")]
        var retained = BudgetRetainedBasis()
        retained.closedBases[period.id] = MoneyCalculations.quantity(try Money("30", currency: .usd))
        let row = try #require(scenario.evaluate(retained: retained).value?.first)
        #expect(row.closedDivergence?.value == (try rational("10")))
        #expect(row.isComplete)
    }
}
