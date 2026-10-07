import Testing
import VeyrandiCore

struct BudgetCaptureTests {
    private func splitScenario(closed: Bool = false) throws -> (BudgetScenario, ClassificationSplit) {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "150", closed: closed)
        let event = try scenario.fixture.expense("100")
        let part = try #require(event.components.first)
        let split = try ClassificationSplit(
            metadata: scenario.fixture.metadata,
            component: .init(spaceID: scenario.fixture.metadata.spaceID, id: part.id), amount: part.amount)
        scenario.events = [try scenario.classified(event, [split])]
        return (scenario, split)
    }

    @Test func differentTagLinksGiveDifferentCapturedInputs() throws {
        let (scenario, split) = try splitScenario()
        let spaceID = scenario.fixture.metadata.spaceID
        let target = ClassificationTarget.split(.init(spaceID: spaceID, id: split.id))
        var first = BudgetCalculationSelection()
        first.tagLinks = [try TagLink(target: target, tag: .init(spaceID: spaceID, id: EntityID()))]
        var second = BudgetCalculationSelection()
        second.tagLinks = [try TagLink(target: target, tag: .init(spaceID: spaceID, id: EntityID()))]
        #expect(
            try scenario.evaluate(selection: first).context.inputs
                != scenario.evaluate(selection: second).context.inputs)
    }

    @Test func differentContextLinksGiveDifferentCapturedInputs() throws {
        let (scenario, _) = try splitScenario()
        let spaceID = scenario.fixture.metadata.spaceID
        let event = try #require(scenario.events.first)
        var first = BudgetCalculationSelection()
        first.contextLinks = [
            try ContextLink(
                metadata: scenario.fixture.metadata, context: .init(spaceID: spaceID, id: EntityID()),
                target: .event(.init(spaceID: spaceID, id: event.id)))
        ]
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
        let (scenario, _) = try splitScenario(closed: true)
        let period = try #require(scenario.periods.first)
        var first = BudgetRetainedBasis()
        first.closedBases[period.id] = MoneyCalculations.quantity(try Money("90", currency: .usd))
        var second = BudgetRetainedBasis()
        second.closedBases[period.id] = MoneyCalculations.quantity(try Money("95", currency: .usd))
        #expect(
            try scenario.evaluate(retained: first).context.inputs != scenario.evaluate(retained: second).context.inputs)
    }
}
