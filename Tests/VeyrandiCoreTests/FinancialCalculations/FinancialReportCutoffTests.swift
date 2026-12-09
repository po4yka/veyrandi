import Foundation
import Testing
import VeyrandiCore

@Suite struct FinancialReportCutoffTests {
    @Test func anEarlierBookingDateCannotIncludeAFutureActual() throws {
        let base = try FinancialEngineFixture()
        let original = try base.expense("20", on: base.day.adding(days: 10))
        let event = try LedgerEvent(
            id: original.id, metadata: original.metadata,
            dates: .init(
                financialDate: original.dates.financialDate, bank: .init(booking: base.day),
                recordedAt: Date(timeIntervalSince1970: 0)),
            content: original.content)
        let result = try report(base, event: event)
        #expect(result.coverage == .complete)
        #expect(result.value?.rows.isEmpty == true)
        #expect(result.value?.totals.netSpending.value == .zero)
    }

    @Test func aFutureActualWithoutBookingDateCannotAddAGap() throws {
        let base = try FinancialEngineFixture()
        let event = try base.expense("20", on: base.day.adding(days: 10))
        let result = try report(base, event: event)
        #expect(result.coverage == .complete)
        #expect(result.value?.rows.isEmpty == true)
    }

    private func report(
        _ base: FinancialEngineFixture, event: LedgerEvent
    ) throws -> FinancialCalculationResult<FinancialReport> {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [event])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        return try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: ledger),
                query: .init(period: .init(start: base.day, end: base.day), dateBasis: .bankBooking)),
            currentReadBasis: base.basis)
    }
}
