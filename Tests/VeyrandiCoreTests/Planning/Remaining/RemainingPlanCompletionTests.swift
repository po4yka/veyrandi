import Testing
import VeyrandiCore

struct RemainingPlanCompletionTests {
    @Test func optionalStageDoesNotBlockExplicitFulfilment() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Delivery", price: "100")
        let obligation = try Obligation(
            metadata: fixture.finance.metadata,
            terms: .init(direction: .payable, due: Money("100", currency: .usd), dueDate: fixture.finance.day))
        let stage = try PaymentStage(
            metadata: fixture.finance.metadata,
            component: .init(spaceID: fixture.finance.metadata.spaceID, id: cost.id),
            obligation: .init(spaceID: fixture.finance.metadata.spaceID, id: obligation.id),
            dueDate: fixture.finance.day)
        let fulfilment = try ComponentFulfilment(
            metadata: fixture.finance.metadata,
            component: stage.component, status: .fulfilled)
        var records = PlanCompletionRecords()
        records.variants = [fixture.variant]
        records.selectedVariants = [fixture.variant.id]
        records.costs = [cost]
        records.fulfilment = [fulfilment]
        records.stages = [stage]
        records.optionalStages = [stage.id]
        let result = try PlanCompletionEngine.evaluate(
            .init(plan: fixture.plan, records: records),
            context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.canComplete == true)
    }
    @Test func missingFulfilmentBlocksWithoutInventedPayment() throws {
        let fixture = try RemainingPlanFixture()
        let cost = try fixture.cost("Required", price: "100")
        var records = PlanCompletionRecords()
        records.variants = [fixture.variant]
        records.selectedVariants = [fixture.variant.id]
        records.costs = [cost]
        let result = try PlanCompletionEngine.evaluate(
            .init(plan: fixture.plan, records: records), context: fixture.context, current: fixture.finance.basis)
        #expect(result.value?.canComplete == false)
        #expect(result.value?.missingFulfilment == [cost.id])
    }

}
