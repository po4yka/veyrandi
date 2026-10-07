import Testing
import VeyrandiCore

struct PlanActualCommitmentTests {
    // F449: a trashed plan has no estimate value; its payable commitments must not make evaluation throw.
    @Test func trashedPlanWithPayableCommitmentReturnsNoValue() throws {
        let fixture = try RemainingPlanFixture()
        let removed = try RecordMetadata(
            spaceID: fixture.finance.metadata.spaceID, createdAt: fixture.finance.metadata.createdAt,
            state: .trashed(removedAt: fixture.finance.metadata.createdAt))
        let plan = try PlannedSpending(id: fixture.plan.id, metadata: removed, definition: fixture.plan.definition)
        let cost = try fixture.cost("Need", price: "100")
        let estimate = try PlanCostEngine.evaluate(
            .init(plan: plan, variants: [fixture.variant], selected: [fixture.variant.id], components: [cost]),
            context: fixture.context, current: fixture.finance.basis)
        let obligation = try Obligation(
            metadata: fixture.finance.metadata,
            terms: .init(direction: .payable, due: Money("40", currency: .usd), dueDate: fixture.finance.day))
        let item = try ObligationCalendar.status(
            obligation: obligation, coverage: [], availableActual: [:], asOf: fixture.finance.day)
        var records = PlanActualRecords()
        records.costs = [cost]
        records.commitments = [item]
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: fixture.finance.book, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value == nil)
        #expect(result.gaps == ["inactive plan"])
    }
}
