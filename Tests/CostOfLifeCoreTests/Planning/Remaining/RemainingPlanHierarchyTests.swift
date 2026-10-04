import CostOfLifeCore
import Testing

struct RemainingPlanHierarchyTests {
    @Test func childCancellationRetainsActualWithoutConsumingParentCashNeed() throws {
        let fixture = try RemainingPlanFixture()
        let parentCost = try fixture.cost("Parent need", price: "50")
        let child = try PlannedSpending(
            metadata: fixture.finance.metadata,
            definition: .init(
                name: "Child", kind: .purchase, status: .cancelled,
                parent: .init(spaceID: fixture.finance.metadata.spaceID, id: fixture.plan.id)))
        let variant = try PlanVariant(
            metadata: fixture.finance.metadata,
            plan: .init(spaceID: fixture.finance.metadata.spaceID, id: child.id), name: "Child variant")
        let childCost = try CostComponent(
            metadata: fixture.finance.metadata,
            variant: .init(spaceID: fixture.finance.metadata.spaceID, id: variant.id),
            definition: .init(
                name: "Child historical", kind: .item,
                pricing: .init(unitPrice: Money("100", currency: .usd), estimate: EstimateRange())))
        var input = PlanCostInput(
            plan: fixture.plan, variants: [fixture.variant, variant], selected: [fixture.variant.id, variant.id],
            components: [parentCost, childCost])
        input.descendants = [child]
        let estimate = try PlanCostEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
        let event = try fixture.finance.expense("80")
        let part = try #require(event.components.first)
        let ledger = try LedgerBook(
            spaceID: fixture.finance.metadata.spaceID, accounts: [fixture.finance.account],
            units: [fixture.finance.unit], openings: [fixture.finance.opening], events: [event])
        var records = PlanActualRecords()
        records.costs = [parentCost, childCost]
        let link = try PlanActualLink(
            metadata: fixture.finance.metadata,
            cost: .init(spaceID: fixture.finance.metadata.spaceID, id: childCost.id),
            actual: .init(spaceID: fixture.finance.metadata.spaceID, id: part.id), share: part.amount)
        records.links = [link]
        let result = try PlanActualEngine.evaluate(
            .init(estimate: estimate, ledger: ledger, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(estimate.value?.cash.target?.value == ExactRational(try ExactDecimal("150")))
        #expect(estimate.value?.intentCash.target?.value == ExactRational(try ExactDecimal("50")))
        #expect(result.value?.grossPaid.value == ExactRational(try ExactDecimal("80")))
        #expect(result.value?.unpaidCash?.value == ExactRational(try ExactDecimal("50")))
    }
}
