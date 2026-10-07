import Testing
import VeyrandiCore

@Suite struct BusinessCalculationTests {
    @Test func allocatedExpenseReducesProfit() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("40")
        let component = try #require(event.components.first)
        let allocation = try BusinessAllocation(
            metadata: base.metadata,
            component: .init(spaceID: base.metadata.spaceID, id: component.id),
            definition: .init(purpose: .expense, share: Money("30", currency: .usd)))
        let book = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let read = BusinessCalculationRead(
            source: try .init(context: context, ledger: book),
            period: try .init(start: base.day, end: base.day), allocations: [allocation])
        let result = try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
        #expect(result.value?.profit.value == (try ExactRational(ExactDecimal("-30"))))
        #expect(result.value?.expenses.value == (try ExactRational(ExactDecimal("30"))))
    }
}

// F810
extension BusinessCalculationTests {
    private func summary(
        _ fixture: LifeCalculationFixture, _ items: [(LedgerEvent, BusinessPurpose)], rate: String? = nil,
        base taxBase: BusinessTaxBase? = nil, periodEnd: FinancialDate? = nil
    ) throws -> FinancialCalculationResult<BusinessSummary> {
        let base = fixture.base
        let allocations = try items.map { event, purpose in
            let component = try #require(event.components.first)
            return try BusinessAllocation(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                definition: .init(purpose: purpose, share: component.amount))
        }
        let period = try FinancialDateRange(start: base.day, end: periodEnd ?? base.day)
        var taxes: [BusinessTaxChoice] = []
        if let rate, let taxBase {
            let rule = try ManualTaxRule(
                metadata: base.metadata, name: "User rate", effective: period, method: .rate(ExactDecimal(rate)))
            taxes = [.init(rule: rule, base: taxBase)]
        }
        let read = BusinessCalculationRead(
            source: try fixture.source(items.map(\.0)), period: period, allocations: allocations, taxes: taxes)
        return try LifeCalculationEngine.business(read, currentReadBasis: base.basis)
    }

    private func exact(_ text: String) throws -> ExactRational { try ExactRational(ExactDecimal(text)) }

    @Test func incomeBaseTaxIgnoresExpenses() throws {
        let fixture = try LifeCalculationFixture()
        let result = try summary(
            fixture, [(fixture.event(.income, amount: "100"), .income), (fixture.base.expense("40"), .expense)],
            rate: "0.1", base: .income)
        #expect(result.value?.profit.value == (try exact("60")))
        #expect(result.value?.estimatedTax.value == (try exact("10")))
        #expect(result.value?.afterTax.value == (try exact("50")))
    }

    @Test func positiveProfitBaseTaxIsZeroForALoss() throws {
        let fixture = try LifeCalculationFixture()
        let result = try summary(
            fixture, [(fixture.event(.income, amount: "100"), .income), (fixture.base.expense("140"), .expense)],
            rate: "0.1", base: .positiveProfit)
        #expect(result.value?.profit.value == (try exact("-40")))
        #expect(result.value?.estimatedTax.value == .zero)
        #expect(result.value?.afterTax.value == (try exact("-40")))
    }

    @Test func manualBaseTaxUsesTheStatedAmount() throws {
        let fixture = try LifeCalculationFixture()
        let amount = ExactQuantity(value: try exact("25"), unit: .money(.usd))
        let result = try summary(
            fixture, [(fixture.event(.income, amount: "100"), .income)], rate: "0.2", base: .manual(amount))
        #expect(result.value?.estimatedTax.value == (try exact("5")))
        #expect(result.value?.afterTax.value == (try exact("95")))
    }

    @Test func refundAllocatedAsExpenseReducesExpensesWithoutAGap() throws {
        let fixture = try LifeCalculationFixture()
        let result = try summary(
            fixture, [(fixture.base.expense("50"), .expense), (fixture.event(.refund, amount: "20"), .expense)])
        #expect(result.value?.expenses.value == (try exact("30")))
        #expect(result.value?.profit.value == (try exact("-30")))
        #expect(result.gaps.isEmpty)
    }

    @Test func assetPurchaseIsReportedApartFromProfit() throws {
        let fixture = try LifeCalculationFixture()
        let result = try summary(
            fixture,
            [
                (fixture.event(.income, amount: "100"), .income),
                (fixture.event(.assetPrincipal, amount: "80"), .assetPurchase),
            ])
        #expect(result.value?.assets.value == (try exact("80")))
        #expect(result.value?.expenses.value == .zero)
        #expect(result.value?.profit.value == (try exact("100")))
    }

    @Test func periodEndingAfterTheCutoffAddsAGapAndKeepsCurrentValues() throws {
        let fixture = try LifeCalculationFixture()
        let result = try summary(
            fixture, [(fixture.event(.income, amount: "100"), .income)], rate: "0.1", base: .income,
            periodEnd: fixture.base.day.adding(days: 3))
        #expect(result.gaps == ["business-future-period"])
        #expect(result.value?.income.value == (try exact("100")))
        #expect(result.value?.estimatedTax.value == (try exact("10")))
    }
}
