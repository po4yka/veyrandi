import Foundation
import Testing
@testable import VeyrandiCore

@Suite struct FinancialMonthlyReportsTests {
    private func source(
        _ base: FinancialEngineFixture, events: [LedgerEvent], cutoff: FinancialDate
    ) throws -> FinancialLedgerRead {
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: events)
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: cutoff, reportingCurrency: .usd)
        return try FinancialLedgerRead(context: context, ledger: ledger)
    }

    private func month(_ month: Int, last: Int) throws -> FinancialDateRange {
        try FinancialDateRange(
            start: FinancialDate(year: 2026, month: month, day: 1),
            end: FinancialDate(year: 2026, month: month, day: last))
    }

    @Test func monthlyReportsCoverEachMonthWithEventsUpToTheCutoff() throws {
        let base = try FinancialEngineFixture()
        let october = try base.expense("10", on: base.day)
        let november = try base.expense("20", on: FinancialDate(year: 2026, month: 11, day: 5))
        let december = try base.expense("30", on: FinancialDate(year: 2026, month: 12, day: 5))
        let reports = try FinancialReportEngine.MonthlyReports(
            source: source(
                base, events: [december, november, october], cutoff: FinancialDate(year: 2026, month: 11, day: 30)))
        let first = try #require(try reports.report(in: month(10, last: 31))?.value)
        let second = try #require(try reports.report(in: month(11, last: 30))?.value)
        #expect(first.rows.map(\.event.id) == [october.id])
        #expect(second.rows.map(\.event.id) == [november.id])
        #expect(try reports.report(in: month(12, last: 31)) == nil)
        #expect(try reports.report(in: month(9, last: 30)) == nil)
    }

    @Test func monthlyReportRejectsAPeriodThatSpansTwoMonths() throws {
        let base = try FinancialEngineFixture()
        let reports = try FinancialReportEngine.MonthlyReports(
            source: source(base, events: [], cutoff: FinancialDate(year: 2026, month: 11, day: 30)))
        let spanning = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 10, day: 20), end: FinancialDate(year: 2026, month: 11, day: 2))
        #expect(throws: DomainValidationError.invalidValue("report month")) {
            try reports.report(in: spanning)
        }
    }

    @Test func sameBankDateFallsBackToTheFinancialDate() throws {
        let base = try FinancialEngineFixture()
        let booking = try base.day.adding(days: 3)
        func make(_ text: String, on date: FinancialDate) throws -> LedgerEvent {
            let template = try base.expense("10", on: date)
            return try LedgerEvent(
                id: .init(try #require(UUID(uuidString: "\(text)-0000-0000-0000-000000000000"))),
                metadata: template.metadata,
                dates: .init(
                    financialDate: date, bank: .init(booking: booking), recordedAt: Date(timeIntervalSince1970: 0)),
                content: template.content)
        }
        let early = try make("ffffffff", on: base.day)
        let late = try make("00000001", on: base.day.adding(days: 1))
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [late, early])
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day.adding(days: 10), reportingCurrency: .usd)
        let result = try FinancialReportEngine.calculate(
            .init(
                source: .init(context: context, ledger: ledger),
                query: .init(period: .init(start: base.day, end: base.day.adding(days: 10)), dateBasis: .bankBooking)),
            currentReadBasis: base.basis)
        #expect(try #require(result.value).rows.map(\.event.id) == [early.id, late.id])
    }
}
