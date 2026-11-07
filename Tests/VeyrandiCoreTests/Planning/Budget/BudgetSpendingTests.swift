import Testing
import VeyrandiCore

struct BudgetSpendingTests {
    private func euroRate(_ scenario: BudgetScenario) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
            provenance: RateProvenance(source: "manual", date: scenario.fixture.day, manualOverride: true))
    }

    @Test func foreignSpendingConvertsWithAnAvailableRate() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        let euro = try scenario.addUnit(currency: .eur)
        scenario.events = [try scenario.event(.expense, "100", unit: euro)]
        scenario.rates = [try euroRate(scenario)]
        let result = try scenario.evaluate()
        #expect(result.value?.first?.spending.value == (try rational("110")))
        #expect(result.gaps.isEmpty)
    }

    @Test func foreignSpendingWithoutARateIsAGapAndNotCounted() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        let euro = try scenario.addUnit(currency: .eur)
        scenario.events = [try scenario.event(.expense, "100", unit: euro), try scenario.event(.expense, "50")]
        let result = try scenario.evaluate()
        #expect(result.value?.first?.spending.value == (try rational("50")))
        #expect(result.gaps.contains { $0.hasPrefix("budget FX EUR") })
    }

    @Test func paidInterestCountsAndReceivedInterestDoesNot() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        scenario.events = [
            try scenario.event(.interest, "7", outgoing: true), try scenario.event(.interest, "3", outgoing: false),
        ]
        #expect(try scenario.evaluate().value?.first?.spending.value == (try rational("7")))
    }

    /// The ledger rejects mixed interest directions when it builds the event, so the budget never sees them.
    @Test func interestWithMixedMovementDirectionsCannotReachTheBudget() throws {
        let scenario = try BudgetScenario()
        let money = try Money("10", currency: .usd)
        let component = try EventComponent(metadata: scenario.fixture.metadata, purpose: .interest, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: scenario.fixture.metadata.spaceID, id: component.id)
        let movements = try [money.negated(), money].map {
            try AccountMovement(
                metadata: scenario.fixture.metadata, component: reference, unit: scenario.fixture.unit, amount: $0)
        }
        #expect(throws: DomainValidationError.self) {
            try LedgerEvent(
                metadata: scenario.fixture.metadata,
                dates: DateRoles(financialDate: scenario.fixture.day, recordedAt: scenario.fixture.metadata.createdAt),
                content: LedgerEventContent(components: [component], movements: movements))
        }
    }

    @Test func thresholdEqualityReachesAndANegativeThresholdIsRejected() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "100")
        scenario.events = [try scenario.fixture.expense("80")]
        let period = try #require(scenario.evaluate().value?.first)
        #expect(period.ratio == (try rational("0.8")))
        #expect(try period.reaches(rational("0.8")) == true)
        #expect(try period.reaches(rational("0.81")) == false)
        #expect(throws: DomainValidationError.self) { try period.reaches(rational("-0.1")) }
    }

    @Test func accountRuleSelectsOnlyItsOwnAccount() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        let other = try scenario.addUnit()
        scenario.events = [try scenario.fixture.expense("40"), try scenario.event(.expense, "25", unit: other)]
        var selection = BudgetCalculationSelection()
        let account = ScopedReference<Account>(spaceID: scenario.fixture.metadata.spaceID, id: other.account.id)
        selection.rules = [try scenario.rule(.init(accounts: [account]))]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("25")))
    }

    // F50: a retained deposit is consumption of the account that held it, although its movement is neutral.
    @Test func accountRuleCountsARetainedDepositOnItsOwnAccount() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        let other = try scenario.addUnit()
        let spaceID = scenario.fixture.metadata.spaceID
        let retained = try EventComponent(
            metadata: scenario.fixture.metadata, purpose: .retainedDeposit, amount: Money("200", currency: .usd))
        let neutral = try AccountMovement(
            metadata: scenario.fixture.metadata, component: .init(spaceID: spaceID, id: retained.id), unit: other,
            amount: Money("0", currency: .usd))
        scenario.events = [
            try scenario.fixture.expense("40"),
            try LedgerEvent(
                metadata: scenario.fixture.metadata, dates: .init(financialDate: scenario.fixture.day),
                content: .init(components: [retained], movements: [neutral])),
        ]
        var selection = BudgetCalculationSelection()
        let account = ScopedReference<Account>(spaceID: spaceID, id: other.account.id)
        selection.rules = [try scenario.rule(.init(accounts: [account]))]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("200")))
    }

    @Test func tagRuleSelectsOnlyTheTaggedSplit() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        let spaceID = scenario.fixture.metadata.spaceID
        let base = try scenario.fixture.expense("100")
        let part = try #require(base.components.first)
        let splits = try ["60", "40"].map {
            try ClassificationSplit(
                metadata: scenario.fixture.metadata, component: .init(spaceID: spaceID, id: part.id),
                amount: Money($0, currency: .usd))
        }
        scenario.events = [try scenario.classified(base, splits)]
        let tag = ScopedReference<VeyrandiCore.Tag>(spaceID: spaceID, id: EntityID())
        var selection = BudgetCalculationSelection()
        selection.tagLinks = [try TagLink(target: .split(.init(spaceID: spaceID, id: splits[0].id)), tag: tag)]
        selection.rules = [try scenario.rule(.init(tags: [tag]))]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("60")))
    }

    @Test func incomeWithoutTheSelectedDateRaisesNoGap() throws {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        scenario.events = [try scenario.event(.income, "100", outgoing: false)]
        var selection = BudgetCalculationSelection()
        selection.dateBasis = .bankBooking
        let result = try scenario.evaluate(selection: selection)
        #expect(result.gaps.isEmpty)
        #expect(result.value?.first?.spending.value == (try rational("0")))
    }

    @Test func expenseWithoutTheSelectedDateRaisesTheGapInEveryPeriod() throws {
        var scenario = try BudgetScenario()
        let first = try scenario.addPeriod(0, 0, limit: "500")
        let second = try scenario.addPeriod(1, 1, limit: "500")
        scenario.events = [try scenario.fixture.expense("40")]
        var selection = BudgetCalculationSelection()
        selection.dateBasis = .bankBooking
        let result = try scenario.evaluate(selection: selection)
        #expect(result.gaps.contains { $0.hasPrefix("budget missing date") })
        #expect(result.value?.map(\.period) == [first.id, second.id])
        #expect(result.value?.allSatisfy { $0.spending.value.isZero } == true)
    }

    /// A classified 100 expense in Food plus an unclassified 20 refund.
    private func foodScenario() throws -> (BudgetScenario, VeyrandiCore.Category) {
        var scenario = try BudgetScenario()
        try scenario.addPeriod(0, 0, limit: "500")
        let food = try VeyrandiCore.Category(metadata: scenario.fixture.metadata, name: "Food", color: .housing)
        scenario.catalog = LedgerCatalog(categories: [food])
        let expense = try scenario.fixture.expense("100")
        let part = try #require(expense.components.first)
        let split = try ClassificationSplit(
            metadata: scenario.fixture.metadata,
            component: .init(spaceID: scenario.fixture.metadata.spaceID, id: part.id), amount: part.amount,
            category: .init(spaceID: scenario.fixture.metadata.spaceID, id: food.id))
        scenario.events = [
            try scenario.classified(expense, [split]), try scenario.event(.refund, "20", outgoing: false),
        ]
        return (scenario, food)
    }

    @Test func unclassifiedRefundIsAGapWhenARuleRestrictsByCategory() throws {
        let (scenario, food) = try foodScenario()
        var selection = BudgetCalculationSelection()
        let reference = ScopedReference<VeyrandiCore.Category>(spaceID: scenario.fixture.metadata.spaceID, id: food.id)
        selection.rules = [try scenario.rule(.init(categories: [reference]))]
        let result = try scenario.evaluate(selection: selection)
        #expect(result.value?.first?.spending.value == (try rational("100")))
        #expect(result.gaps.contains { $0.hasPrefix("budget unclassified refund") })
    }

    @Test func unclassifiedRefundReducesSpendingWithoutCategoryRules() throws {
        let (scenario, _) = try foodScenario()
        let result = try scenario.evaluate()
        #expect(result.value?.first?.spending.value == (try rational("80")))
        #expect(result.gaps.isEmpty)
    }
}
