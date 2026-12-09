import Foundation
import Testing
import VeyrandiCore

struct RemainingCoverageTests {
    @Test func missingSelectedDateCannotClaimBudgetRemaining() throws {
        let fixture = try FinancialEngineFixture()
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [fixture.expense("100")])
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Food", mode: .expenseLimit, currency: .usd))
        let period = try BudgetPeriod(
            metadata: fixture.metadata,
            budget: .init(spaceID: fixture.metadata.spaceID, id: budget.id),
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day),
                limit: Money("150", currency: .usd), rollover: BudgetRollover()))
        var selection = BudgetCalculationSelection()
        selection.dateBasis = .bankBooking
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger, selection: selection),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.remaining == nil)
        #expect(result.value?.first?.ratio == nil)
        #expect(!result.gaps.isEmpty)
    }
    @Test func missingActualFxCannotClaimPlanVariance() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Item", price: "100")
        let foreignUnit = try AccountUnit(
            metadata: fixture.finance.metadata, account: fixture.finance.unit.account, currency: .eur)
        let part = try EventComponent(
            metadata: fixture.finance.metadata, purpose: .expense, amount: Money("100", currency: .eur))
        let movement = try AccountMovement(
            metadata: fixture.finance.metadata,
            component: .init(spaceID: fixture.finance.metadata.spaceID, id: part.id), unit: foreignUnit,
            amount: part.amount.negated())
        let event = try LedgerEvent(
            metadata: fixture.finance.metadata,
            dates: .init(financialDate: fixture.finance.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [part], movements: [movement]))
        let ledger = try LedgerBook(
            spaceID: fixture.finance.metadata.spaceID, accounts: [fixture.finance.account],
            units: [fixture.finance.unit, foreignUnit], openings: [fixture.finance.opening], events: [event])
        var records = PlanActualRecords()
        records.costs = [cost]
        records.links.append(
            try PlanActualLink(
                metadata: fixture.finance.metadata,
                cost: .init(spaceID: fixture.finance.metadata.spaceID, id: cost.id),
                actual: .init(spaceID: fixture.finance.metadata.spaceID, id: part.id), share: part.amount)
        )
        let estimate = try fixture.estimate([cost])
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.variance == nil)
        #expect(result.value?.unpaidCash == nil)
        #expect(!result.gaps.isEmpty)
    }
}
