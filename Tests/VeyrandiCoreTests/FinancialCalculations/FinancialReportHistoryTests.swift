import Testing
import VeyrandiCore

@Suite struct FinancialReportHistoryTests {
    @Test func financialHistorySpansInputBatchesWithoutLosingEvidence() throws {
        let base = try FinancialEngineFixture()
        let later = try base.day.adding(days: 1)
        let events = try (0..<33333).map { _ in try base.expense("0.01") }
        let ledger = try LedgerBook(
            spaceID: base.basis.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events)
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: later, reportingCurrency: .usd)
        let empty = try FinancialReportRead(
            context: context, ledger: ledger, query: .init(period: .init(start: later, end: later)))
        let skipped = try FinancialReportEngine.calculate(empty, currentReadBasis: base.basis)
        #expect(skipped.value?.rows.isEmpty == true)
        #expect(skipped.context.inputs.count == 3)
        let selected = try FinancialReportRead(
            context: context, ledger: ledger, query: .init(period: .init(start: base.day, end: later)))
        let result = try FinancialReportEngine.calculate(selected, currentReadBasis: base.basis)
        let report = try #require(result.value)
        #expect(report.rows.count == events.count)
        #expect(report.totals.netSpending.value == (try ExactRational(ExactDecimal("333.33"))))
        #expect(result.context.inputs.count == 100002)
        #expect(Set(result.context.inputs.map(\.reference)).count == 100002)
        #expect(throws: DomainValidationError.outOfRange("financial inputs")) {
            try FinancialCalculationContext(
                basis: base.basis, cutoff: later, reportingCurrency: .usd, inputs: result.context.inputs)
        }
    }

    @Test func aRefundIncludesItsEarlierPurchaseButNotUnrelatedHistory() throws {
        let base = try FinancialEngineFixture()
        let date = try base.day.adding(days: 35)
        let purchase = try base.expense("10")
        let unrelated = try base.expense("5")
        let amount = try Money("2", currency: .usd)
        let part = try EventComponent(metadata: base.metadata, purpose: .refund, amount: amount)
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: base.basis.spaceID, id: part.id),
            unit: base.unit, amount: amount)
        let allocation = try RefundAllocation(
            refund: movement.component, purchase: purchase.movements[0].component, amount: amount,
            coverageBasis: .init(purchaseMoney: amount))
        let link = try RefundLink(metadata: base.metadata, allocation: allocation, received: amount)
        let refund = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: date, recordedAt: base.metadata.createdAt),
            content: .init(components: [part], movements: [movement], annotations: .init(refundLinks: [link])))
        let book = try LedgerBook(
            spaceID: base.basis.spaceID, accounts: [base.account], units: [base.unit],
            events: [unrelated, purchase, refund])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: date, reportingCurrency: .usd)
        func run(_ day: FinancialDate) throws -> FinancialCalculationResult<FinancialReport> {
            let read = try FinancialReportRead(
                context: context, ledger: book, query: .init(period: .init(start: day, end: day)))
            return try FinancialReportEngine.calculate(read, currentReadBasis: base.basis)
        }
        let prior = try run(base.day)
        let current = try run(date)
        let inputs = Set(current.context.inputs.map(\.reference.rawValue))
        #expect(inputs.contains(purchase.id.rawValue))
        #expect(inputs.contains(refund.id.rawValue))
        #expect(!inputs.contains(unrelated.id.rawValue))
        #expect(current.value?.rows.map(\.event.id) == [refund.id])
        let compared = try FinancialReportEngine.compare(
            previous: prior, current: current, currentReadBasis: base.basis)
        #expect(compared.context.inputs.contains { $0.reference.rawValue == unrelated.id.rawValue })
        #expect(compared.value?.change.value == (try ExactRational(ExactDecimal("-17"))))
    }
}
