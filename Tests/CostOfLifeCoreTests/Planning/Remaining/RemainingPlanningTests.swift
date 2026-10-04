import CostOfLifeCore
import Testing

struct RemainingPlanningTests {
    @Test func positiveBudgetCarryNeverCarriesDeficit() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("120")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account],
            units: [fixture.unit], openings: [fixture.opening], events: [event])
        let budget = try Budget(
            metadata: fixture.metadata,
            definition: BudgetDefinition(
                name: "Food",
                mode: .expenseLimit, currency: .usd))
        let period = try BudgetPeriod(
            metadata: fixture.metadata,
            budget: .init(spaceID: fixture.metadata.spaceID, id: budget.id),
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day),
                limit: Money("100", currency: .usd), rollover: BudgetRollover(mode: .positiveOnly)))
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.carry?.value == .zero)
        #expect(result.value?.first?.remaining?.value == ExactRational(try ExactDecimal("-20")))
    }
}
