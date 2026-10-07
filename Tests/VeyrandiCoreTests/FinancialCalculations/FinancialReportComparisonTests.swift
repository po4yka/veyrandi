import Testing
import VeyrandiCore

@Suite struct FinancialReportComparisonTests {
    private struct Periods {
        let base: FinancialEngineFixture
        let source: FinancialLedgerRead

        init(reportingCurrency: Currency = .usd, spendingOn spendingDay: Int = 0) throws {
            base = try FinancialEngineFixture()
            let event = try base.expense("100", on: base.day.adding(days: spendingDay))
            let ledger = try LedgerBook(
                spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
                openings: [base.opening], events: [event])
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day.adding(days: 40), reportingCurrency: reportingCurrency)
            source = try FinancialLedgerRead(context: context, ledger: ledger)
        }

        func report(days: ClosedRange<Int>) throws -> FinancialCalculationResult<FinancialReport> {
            try FinancialReportEngine.calculate(
                .init(
                    source: source,
                    query: .init(
                        period: .init(
                            start: base.day.adding(days: days.lowerBound), end: base.day.adding(days: days.upperBound)))
                ),
                currentReadBasis: base.basis)
        }

        func compare(
            previous: ClosedRange<Int>, current: ClosedRange<Int>
        ) throws -> FinancialCalculationResult<FinancialPeriodComparison> {
            try FinancialReportEngine.compare(
                previous: report(days: previous), current: report(days: current), currentReadBasis: base.basis)
        }
    }

    @Test(arguments: [(10...19, 0...9), (0...9, 5...14), (0...9, 9...18), (0...9, 0...9)])
    func periodsThatAreNotInOrderWithoutOverlapAreRejected(previous: ClosedRange<Int>, current: ClosedRange<Int>) throws
    {
        let periods = try Periods()
        #expect(throws: DomainValidationError.invalidValue("unaligned reports")) {
            try periods.compare(previous: previous, current: current)
        }
    }

    @Test func adjacentPeriodsOfUnequalLengthCompareAndReportTheLengthDifference() throws {
        let periods = try Periods(spendingOn: 10)
        let result = try periods.compare(previous: 0...9, current: 10...39)
        let comparison = try #require(result.value)
        #expect(comparison.sameDuration == false)
        #expect(comparison.change.value == (try ExactRational(ExactDecimal("100"))))
    }

    @Test func gapIdsNameTheSideThatIsIncomplete() throws {
        let periods = try Periods(reportingCurrency: .eur)
        let result = try periods.compare(previous: 0...9, current: 10...19)
        #expect(result.gaps.contains("previous:report-rate:USD"))
        #expect(!result.gaps.contains { $0.hasPrefix("current:") })
        #expect(!result.gaps.contains("report-rate:USD"))
    }
}
