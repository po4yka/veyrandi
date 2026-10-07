import Testing
import VeyrandiCore

@Suite struct BillReviewTests {
    // F490
    @Test func billActualAfterCutoffReturnsGapNotThrow() throws {
        let fixture = try BillReviewFixture()
        let future = try FinancialDate(year: 2026, month: 10, day: 10)
        let parts = try fixture.parts(actualDate: future)
        let read = fixture.read(parts, source: try fixture.source([parts.event]))
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        #expect(result.value == nil)
        #expect(result.gaps == ["bill-future-actual"])
    }

    @Test func billActualOnCutoffHasSummaryAndNoGap() throws {
        let fixture = try BillReviewFixture()
        let parts = try fixture.parts()
        let read = fixture.read(parts, source: try fixture.source([parts.event]))
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("40"))))
        #expect(result.gaps.isEmpty)
    }

    // G-life-2
    @Test func twoBillsCannotOverClaimOneReceivableDebt() throws {
        let fixture = try BillReviewFixture()
        let debt = try fixture.debt(principal: "100")
        let first = try fixture.parts(personal: "20", shared: "80", debt: debt)
        let second = try fixture.parts(personal: "20", shared: "80", debt: debt)
        let source = try fixture.source([first.event, second.event])
        let reads = [first, second].map { fixture.read($0, source: source, debts: [debt]) }
        for read in reads { _ = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis) }
        #expect(throws: DomainValidationError.outOfRange("bill receivable coverage")) {
            try LifeCalculationEngine.validateBillPortfolio(reads, currentReadBasis: fixture.base.basis)
        }
    }

    @Test func billsWithinTheDebtPrincipalPassPortfolioValidation() throws {
        let fixture = try BillReviewFixture()
        let debt = try fixture.debt(principal: "100")
        let first = try fixture.parts(personal: "60", shared: "40", debt: debt)
        let second = try fixture.parts(personal: "40", shared: "60", debt: debt)
        let source = try fixture.source([first.event, second.event])
        let reads = [first, second].map { fixture.read($0, source: source, debts: [debt]) }
        try LifeCalculationEngine.validateBillPortfolio(reads, currentReadBasis: fixture.base.basis)
    }

    @Test func portfolioRejectsTheSameBillTwice() throws {
        let fixture = try BillReviewFixture()
        let parts = try fixture.parts()
        let read = fixture.read(parts, source: try fixture.source([parts.event]))
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try LifeCalculationEngine.validateBillPortfolio([read, read], currentReadBasis: fixture.base.basis)
        }
    }
}
