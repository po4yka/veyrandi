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

    @Test func tagAndContextRulesSelectOnlyAssociatedSplits() throws {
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
        let context = ScopedReference<Context>(spaceID: spaceID, id: EntityID())
        var selection = BudgetCalculationSelection()
        selection.tags[splits[0].id] = [tag]
        selection.contexts[splits[1].id] = [context]
        selection.rules = [try scenario.rule(.init(tags: [tag]))]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("60")))
        selection.rules = [try scenario.rule(.init(contexts: [context]))]
        #expect(try scenario.evaluate(selection: selection).value?.first?.spending.value == (try rational("40")))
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
}
