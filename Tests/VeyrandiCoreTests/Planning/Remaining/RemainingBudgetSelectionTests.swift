import Testing
import VeyrandiCore

struct RemainingBudgetSelectionTests {
    @Test func futureFinancialActualIsExcludedFromBankDateBudget() throws {
        let fixture = try FinancialEngineFixture()
        let future = try fixture.expense("100", on: fixture.day.adding(days: 1))
        let event = try LedgerEvent(
            id: future.id, metadata: future.metadata,
            dates: .init(
                financialDate: future.dates.financialDate,
                bank: .init(booking: fixture.day), recordedAt: future.dates.recordedAt),
            content: future.content)
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Expense", mode: .expenseLimit, currency: .usd))
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: .init(spaceID: fixture.metadata.spaceID, id: budget.id),
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day), limit: Money("150", currency: .usd),
                rollover: BudgetRollover()))
        var selection = BudgetCalculationSelection()
        selection.dateBasis = .bankBooking
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger, selection: selection),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.spending.value == .zero)
        #expect(result.gaps.isEmpty)
    }

    @Test func exclusionOnlyRulesRetainDefaultInclusion() throws {
        let fixture = try FinancialEngineFixture()
        let excluded = try Category(metadata: fixture.metadata, name: "Excluded", color: .housing)
        let event = try fixture.expense("100")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event], catalog: .init(categories: [excluded]))
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Food", mode: .expenseLimit, currency: .usd))
        let reference = ScopedReference<Budget>(spaceID: fixture.metadata.spaceID, id: budget.id)
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: reference,
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day), limit: Money("150", currency: .usd),
                rollover: BudgetRollover()))
        var selection = BudgetCalculationSelection()
        selection.rules.append(
            try BudgetRule(
                metadata: fixture.metadata, budget: reference, rank: 0,
                selection: .init(
                    categories: [.init(spaceID: fixture.metadata.spaceID, id: excluded.id)], excluded: true))
        )
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger, selection: selection),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.spending.value == ExactRational(try ExactDecimal("100")))
    }
    @Test func parentCategoryIncludesDescendantsWithoutDuplicateSplit() throws {
        let fixture = try FinancialEngineFixture()
        let parent = try Category(metadata: fixture.metadata, name: "Food", color: .housing)
        let child = try Category(
            metadata: fixture.metadata, name: "Groceries",
            parent: .init(spaceID: fixture.metadata.spaceID, id: parent.id), color: .housing)
        let event = try fixture.expense("100")
        let part = try #require(event.components.first)
        let split = try ClassificationSplit(
            metadata: fixture.metadata,
            component: .init(spaceID: fixture.metadata.spaceID, id: part.id), amount: part.amount,
            category: .init(spaceID: fixture.metadata.spaceID, id: child.id))
        let classified = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(components: event.components, movements: event.movements, classifications: [split]))
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [classified], catalog: .init(categories: [parent, child]))
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Food", mode: .expenseLimit, currency: .usd))
        let reference = ScopedReference<Budget>(spaceID: fixture.metadata.spaceID, id: budget.id)
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: reference,
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day), limit: Money("150", currency: .usd),
                rollover: BudgetRollover()))
        var selection = BudgetCalculationSelection()
        selection.rules.append(
            try BudgetRule(
                metadata: fixture.metadata, budget: reference, rank: 0,
                selection: .init(categories: [.init(spaceID: fixture.metadata.spaceID, id: parent.id)]))
        )
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger, selection: selection),
            context: context, current: fixture.basis)
        #expect(result.value?.first?.spending.value == ExactRational(try ExactDecimal("100")))
    }
    @Test func confirmedRefundReducesSpendingOnSelectedDate() throws {
        let fixture = try FinancialEngineFixture()
        let refund = try EventComponent(
            metadata: fixture.metadata, purpose: .refund, amount: Money("20", currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.metadata.spaceID, id: refund.id),
            unit: fixture.unit, amount: refund.amount)
        let event = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(financialDate: fixture.day, recordedAt: fixture.metadata.createdAt),
            content: .init(components: [refund], movements: [movement]))
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [fixture.expense("100"), event])
        let budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Expense", mode: .expenseLimit, currency: .usd))
        let period = try BudgetPeriod(
            metadata: fixture.metadata, budget: .init(spaceID: fixture.metadata.spaceID, id: budget.id),
            definition: .init(
                dates: .init(start: fixture.day, end: fixture.day), limit: Money("150", currency: .usd),
                rollover: BudgetRollover()))
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try BudgetEngine.evaluate(
            .init(budget: budget, periods: [period], ledger: ledger), context: context, current: fixture.basis)
        #expect(result.value?.first?.spending.value == ExactRational(try ExactDecimal("80")))
        #expect(result.value?.first?.remaining?.value == ExactRational(try ExactDecimal("70")))
    }

}
