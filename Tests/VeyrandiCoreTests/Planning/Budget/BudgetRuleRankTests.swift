import Testing
import VeyrandiCore

struct BudgetRuleRankTests {
    private func evaluate(
        include: Int?, exclude: Int?
    ) throws -> FinancialCalculationResult<[BudgetPeriodCalculation]> {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        scenario.events = [try scenario.fixture.expense("40")]
        var selection = BudgetCalculationSelection()
        if let include { selection.rules.append(try scenario.rule(rank: include, .init())) }
        if let exclude { selection.rules.append(try scenario.rule(rank: exclude, .init(excluded: true))) }
        return try scenario.evaluate(selection: selection)
    }

    @Test func lowerRankIncludeBeatsHigherRankExclude() throws {
        let result = try evaluate(include: 1, exclude: 5)
        #expect(result.value?.first?.spending.value == (try rational("40")))
        #expect(result.gaps.isEmpty)
    }

    @Test func lowerRankExcludeBeatsHigherRankInclude() throws {
        let result = try evaluate(include: 5, exclude: 1)
        #expect(result.value?.first?.spending.value == (try rational("0")))
        #expect(result.gaps.isEmpty)
    }

    @Test func equalRanksExcludeAndRaiseAReviewGap() throws {
        let result = try evaluate(include: 3, exclude: 3)
        #expect(result.value?.first?.spending.value == (try rational("0")))
        #expect(result.gaps.contains { $0.hasPrefix("budget rule review") })
    }

    @Test func ruleOrderIsARankAndFundingOrderIsAPriority() throws {
        let rule = try BudgetScenario().rule()
        let ruleFields = Mirror(reflecting: rule).children.compactMap(\.label)
        #expect(ruleFields.contains("rank"))
        #expect(!ruleFields.contains("priority"))
        let definition = try FundingDefinition(purpose: .plan, priority: 7)
        #expect(Mirror(reflecting: definition).children.compactMap(\.label).contains("priority"))
    }

    @Test func noMatchingRuleKeepsTheDefaultInclusion() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        scenario.events = [try scenario.fixture.expense("40")]
        let none = ScopedReference<Account>(spaceID: scenario.fixture.metadata.spaceID, id: EntityID())
        var selection = BudgetCalculationSelection()
        selection.rules = [try scenario.rule(.init(accounts: [none], excluded: true))]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("40")))
    }
}
