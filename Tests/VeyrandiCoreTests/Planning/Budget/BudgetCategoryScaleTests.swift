import Testing
import VeyrandiCore

/// A budget over many classified events keeps its exact spending per category rule. The `.timeLimit` trait only
/// catches a hang. The pinned results prove the spending, and the growth for doubled input is recorded in evidence.md
/// and not asserted.
@Suite struct BudgetCategoryScaleTests {
    private let eventCount = 2_000

    /// Two roots with ten children each and ten leaves under every child. Event `i` is classified to leaf `i % 200`,
    /// so the first hundred leaves belong to the first root.
    private func scenario() throws -> (
        scenario: BudgetScenario, roots: [VeyrandiCore.Category], children: [VeyrandiCore.Category]
    ) {
        var scenario = try BudgetScenario()
        let metadata = scenario.fixture.metadata
        let space = metadata.spaceID
        try scenario.addPeriod(0, 29, limit: "100000")
        scenario.cutoffOffset = 40
        var roots: [VeyrandiCore.Category] = []
        var children: [VeyrandiCore.Category] = []
        var leaves: [VeyrandiCore.Category] = []
        for root in ["Food", "Other"] {
            let parent = try VeyrandiCore.Category(metadata: metadata, name: root, color: .housing)
            roots.append(parent)
            for child in 0..<10 {
                let middle = try VeyrandiCore.Category(
                    metadata: metadata, name: "\(root) \(child)", parent: .init(spaceID: space, id: parent.id),
                    color: .housing)
                children.append(middle)
                for leaf in 0..<10 {
                    leaves.append(
                        try VeyrandiCore.Category(
                            metadata: metadata, name: "\(root) \(child).\(leaf)",
                            parent: .init(spaceID: space, id: middle.id), color: .housing))
                }
            }
        }
        scenario.catalog = .init(categories: roots + children + leaves)
        for index in 0..<eventCount {
            let event = try scenario.event(.expense, "1", day: index % 30)
            let part = try #require(event.components.first)
            let split = try ClassificationSplit(
                metadata: metadata, component: .init(spaceID: space, id: part.id), amount: part.amount,
                category: .init(spaceID: space, id: leaves[index % 200].id))
            scenario.events.append(try scenario.classified(event, [split]))
        }
        return (scenario, roots, children)
    }

    private func spending(
        _ scenario: BudgetScenario, rule category: VeyrandiCore.Category, descendants: Bool = true
    ) throws -> ExactRational {
        var selection = BudgetCalculationSelection()
        selection.includeCategoryDescendants = descendants
        let named = ScopedReference<VeyrandiCore.Category>(spaceID: scenario.fixture.metadata.spaceID, id: category.id)
        selection.rules = [try scenario.rule(.init(categories: [named]))]
        let result = try scenario.evaluate(selection: selection)
        #expect(result.gaps.isEmpty)
        return try #require(result.value?.first).spending.value
    }

    @Test(.timeLimit(.minutes(1))) func categoryRulesSelectTheirSubtreeAmongManyEvents() throws {
        let (scenario, roots, children) = try scenario()
        let perLeaf = eventCount / 200
        #expect(try spending(scenario, rule: roots[0]) == ExactRational(ExactDecimal(String(100 * perLeaf))))
        #expect(try spending(scenario, rule: roots[1]) == ExactRational(ExactDecimal(String(100 * perLeaf))))
        #expect(try spending(scenario, rule: children[0]) == ExactRational(ExactDecimal(String(10 * perLeaf))))
        #expect(try spending(scenario, rule: roots[0], descendants: false) == .zero)
    }
}
