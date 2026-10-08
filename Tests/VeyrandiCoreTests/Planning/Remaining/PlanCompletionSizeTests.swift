import Testing
import VeyrandiCore

struct PlanCompletionSizeTests {
    // F456: completion input is bounded like plan cost input.
    @Test(arguments: [10_000, 10_001])
    func inputSizeIsBounded(costCount: Int) throws {
        let fixture = try RemainingPlanFixture()
        var records = PlanCompletionRecords()
        records.variants = [fixture.variant]
        records.selectedVariants = [fixture.variant.id]
        records.costs = try (0..<costCount).map { try fixture.cost("Cost \($0)", price: "1") }
        let input = PlanCompletionInput(plan: fixture.plan, records: records)
        if costCount <= 10_000 {
            let result = try PlanCompletionEngine.evaluate(
                input, context: fixture.context, current: fixture.finance.basis)
            #expect(result.value?.missingFulfilment.count == costCount)
        } else {
            #expect(throws: DomainValidationError.outOfRange("plan calculation size")) {
                try PlanCompletionEngine.evaluate(input, context: fixture.context, current: fixture.finance.basis)
            }
        }
    }
}
