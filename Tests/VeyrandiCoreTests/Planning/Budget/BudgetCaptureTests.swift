import Testing
import VeyrandiCore

struct BudgetCaptureTests {
    private func splitScenario() throws -> (BudgetScenario, ClassificationSplit) {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "150")
        let event = try scenario.fixture.expense("100")
        let part = try #require(event.components.first)
        let split = try ClassificationSplit(
            metadata: scenario.fixture.metadata,
            component: .init(spaceID: scenario.fixture.metadata.spaceID, id: part.id), amount: part.amount)
        scenario.events = [
            try LedgerEvent(
                id: event.id, metadata: event.metadata, dates: event.dates,
                content: .init(components: event.components, movements: event.movements, classifications: [split]))
        ]
        return (scenario, split)
    }

    @Test func differentTagAssociationsGiveDifferentCapturedInputs() throws {
        let (scenario, split) = try splitScenario()
        let spaceID = scenario.fixture.metadata.spaceID
        var first = BudgetCalculationSelection()
        first.tags[split.id] = [.init(spaceID: spaceID, id: EntityID<VeyrandiCore.Tag>())]
        var second = BudgetCalculationSelection()
        second.tags[split.id] = [.init(spaceID: spaceID, id: EntityID<VeyrandiCore.Tag>())]
        #expect(
            try scenario.evaluate(selection: first).context.inputs
                != scenario.evaluate(selection: second).context.inputs)
    }

    @Test func differentContextAssociationsGiveDifferentCapturedInputs() throws {
        let (scenario, split) = try splitScenario()
        let spaceID = scenario.fixture.metadata.spaceID
        var first = BudgetCalculationSelection()
        first.contexts[split.id] = [.init(spaceID: spaceID, id: EntityID<Context>())]
        let second = BudgetCalculationSelection()
        #expect(
            try scenario.evaluate(selection: first).context.inputs
                != scenario.evaluate(selection: second).context.inputs)
    }

    @Test func dateBasisAndDescendantFlagChangeCapturedInputs() throws {
        let (scenario, _) = try splitScenario()
        var bank = BudgetCalculationSelection()
        bank.dateBasis = .bankBooking
        var flat = BudgetCalculationSelection()
        flat.includeCategoryDescendants = false
        let base = try scenario.evaluate().context.inputs
        #expect(try scenario.evaluate(selection: bank).context.inputs != base)
        #expect(try scenario.evaluate(selection: flat).context.inputs != base)
    }

    @Test func closedBasisChangesCapturedInputs() throws {
        let (scenario, _) = try splitScenario()
        let period = try #require(scenario.periods.first)
        var first = BudgetRetainedBasis()
        first.closedBases[period.id] = MoneyCalculations.quantity(try Money("90", currency: .usd))
        var second = BudgetRetainedBasis()
        second.closedBases[period.id] = MoneyCalculations.quantity(try Money("95", currency: .usd))
        #expect(
            try scenario.evaluate(retained: first).context.inputs != scenario.evaluate(retained: second).context.inputs)
    }
}
