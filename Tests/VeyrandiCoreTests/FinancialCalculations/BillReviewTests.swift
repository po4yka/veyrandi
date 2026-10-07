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
}
