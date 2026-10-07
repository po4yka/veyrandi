import Testing
import VeyrandiCore

struct BudgetAssociationTests {
    private struct Setup {
        var scenario: BudgetScenario
        let event: LedgerEvent
        let tag: ScopedReference<VeyrandiCore.Tag>
        let context: ScopedReference<Context>
        var spaceID: SpaceID { scenario.fixture.metadata.spaceID }
        var eventReference: ScopedReference<LedgerEvent> { .init(spaceID: spaceID, id: event.id) }
        var componentReference: ScopedReference<EventComponent> {
            .init(spaceID: spaceID, id: event.components[0].id)
        }
    }

    /// One 100 USD expense plus a 25 USD expense that carries no association.
    private func setup(splits: [String] = []) throws -> Setup {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        var event = try scenario.fixture.expense("100")
        if !splits.isEmpty {
            let part = try #require(event.components.first)
            let records = try splits.map {
                try ClassificationSplit(
                    metadata: scenario.fixture.metadata,
                    component: .init(spaceID: scenario.fixture.metadata.spaceID, id: part.id),
                    amount: Money($0, currency: .usd))
            }
            event = try scenario.classified(event, records)
        }
        scenario.events = [event, try scenario.fixture.expense("25")]
        let spaceID = scenario.fixture.metadata.spaceID
        return Setup(
            scenario: scenario, event: event, tag: .init(spaceID: spaceID, id: EntityID()),
            context: .init(spaceID: spaceID, id: EntityID()))
    }

    private func spending(_ setup: Setup, _ selection: BudgetCalculationSelection) throws -> ExactRational? {
        try setup.scenario.evaluate(selection: selection).value?.first?.spending.value
    }

    private func tagSelection(_ setup: Setup, _ target: ClassificationTarget) throws -> BudgetCalculationSelection {
        var selection = BudgetCalculationSelection()
        selection.tagLinks = [try TagLink(target: target, tag: setup.tag)]
        selection.rules = [try setup.scenario.rule(.init(tags: [setup.tag]))]
        return selection
    }

    private func contextLink(
        _ setup: Setup, state: LifecycleState = .active, attribution: ContextAttribution = .fullReference,
        target: ContextTarget? = nil
    ) throws -> ContextLink {
        try ContextLink(
            metadata: setup.scenario.metadata(state), context: setup.context,
            target: target ?? .event(setup.eventReference), attribution: attribution)
    }

    private func contextSelection(_ setup: Setup, _ links: [ContextLink]) throws -> BudgetCalculationSelection {
        var selection = BudgetCalculationSelection()
        selection.contextLinks = links
        selection.rules = [try setup.scenario.rule(.init(contexts: [setup.context]))]
        return selection
    }

    @Test func tagLinkOnAnUnsplitComponentMatchesATagRule() throws {
        let setup = try setup()
        let selection = try tagSelection(setup, .component(setup.componentReference))
        #expect(try spending(setup, selection) == (try rational("100")))
    }

    @Test func tagLinkOnAnEventMatchesATagRule() throws {
        let setup = try setup()
        let selection = try tagSelection(setup, .event(setup.eventReference))
        #expect(try spending(setup, selection) == (try rational("100")))
    }

    @Test func tagLinkOnASplitMatchesOnlyThatSplit() throws {
        let setup = try setup(splits: ["60", "40"])
        let split = try #require(setup.event.content.classifications.first)
        let selection = try tagSelection(setup, .split(.init(spaceID: setup.spaceID, id: split.id)))
        #expect(try spending(setup, selection) == (try rational("60")))
    }

    @Test func tagLinkOnAnEventReachesEverySplit() throws {
        let setup = try setup(splits: ["60", "40"])
        let selection = try tagSelection(setup, .event(setup.eventReference))
        #expect(try spending(setup, selection) == (try rational("100")))
    }

    @Test func contextLinkOnAnEventMatchesAContextRule() throws {
        let setup = try setup()
        let selection = try contextSelection(setup, [contextLink(setup)])
        #expect(try spending(setup, selection) == (try rational("100")))
    }

    @Test func trashedContextLinkDoesNotMatch() throws {
        let setup = try setup()
        let selection = try contextSelection(setup, [contextLink(setup, state: BudgetScenario.trashed)])
        #expect(try spending(setup, selection) == (try rational("0")))
    }

    @Test func apportionedContextLinkIsAGapAndNotCounted() throws {
        let setup = try setup()
        let share = try Money("30", currency: .usd)
        let selection = try contextSelection(setup, [contextLink(setup, attribution: .apportioned(share))])
        let result = try setup.scenario.evaluate(selection: selection)
        #expect(result.value?.first?.spending.value == (try rational("0")))
        #expect(result.gaps.contains { $0.hasPrefix("budget context share") })
    }

    @Test func linksToMissingTargetsAreRejected() throws {
        let setup = try setup()
        let missingEvent = ScopedReference<LedgerEvent>(spaceID: setup.spaceID, id: EntityID())
        var tagged = BudgetCalculationSelection()
        tagged.tagLinks = [try TagLink(target: .event(missingEvent), tag: setup.tag)]
        #expect(throws: DomainValidationError.self) { try spending(setup, tagged) }
        var linked = BudgetCalculationSelection()
        linked.contextLinks = [try contextLink(setup, target: .event(missingEvent))]
        #expect(throws: DomainValidationError.self) { try spending(setup, linked) }
    }
}
