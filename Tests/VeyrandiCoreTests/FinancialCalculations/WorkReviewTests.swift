import Foundation
import Testing
import VeyrandiCore

@Suite struct WorkReviewTests {
    struct Parts {
        let base: FinancialEngineFixture
        let space: SpaceID
        let job: Job
        let terms: PayTerms

        init(basis: PayBasis? = nil, overtime: String = "1", deduction: String = "0") throws {
            base = try FinancialEngineFixture()
            space = base.metadata.spaceID
            job = try Job(metadata: base.metadata, name: "Synthetic work")
            terms = try PayTerms(
                metadata: base.metadata, job: .init(spaceID: space, id: job.id),
                effective: .init(start: base.day, end: base.day),
                definition: .init(
                    basis: basis ?? .hourly(Money("10", currency: .usd)),
                    adjustments: .init(
                        overtimeMultiplier: ExactDecimal(overtime), userDeductionRate: ExactDecimal(deduction))))
        }

        func shift(
            _ start: TimeInterval, _ end: TimeInterval, breakSeconds: TimeInterval = 0, metadata: RecordMetadata? = nil
        ) throws -> Shift {
            try Shift(
                metadata: metadata ?? base.metadata, job: .init(spaceID: space, id: job.id),
                terms: .init(spaceID: space, id: terms.id),
                timing: ShiftTiming(
                    startedAt: Date(timeIntervalSince1970: start), endedAt: Date(timeIntervalSince1970: end),
                    unpaidBreakSeconds: breakSeconds))
        }

        func entry(
            _ shift: Shift, overtime: String = "0", pieces: String = "0", periods: String = "0"
        ) throws -> WorkPayEntry {
            try WorkPayEntry(
                shift: shift, financialDate: base.day, overtimeSeconds: ExactDecimal(overtime),
                pieces: ExactDecimal(pieces), fixedPeriods: ExactDecimal(periods))
        }

        func calculate(
            _ entries: [WorkPayEntry], reporting: Currency = .usd, rates: [ExchangeRateBasis] = []
        ) throws -> FinancialCalculationResult<WorkPayTotals> {
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day, reportingCurrency: reporting, rates: rates)
            return try LifeCalculationEngine.work(
                WorkPayRead(context: context, job: job, terms: [terms], entries: entries),
                currentReadBasis: base.basis)
        }

        func removed() throws -> RecordMetadata {
            try RecordMetadata.fixture(
                spaceID: space, createdAt: base.metadata.createdAt, state: .trashed(removedAt: base.metadata.createdAt))
        }
    }

    // G-life-7
    @Test func overlappingShiftsOfOneJobAreRejected() throws {
        let parts = try Parts()
        let morning = try parts.entry(parts.shift(28800, 43200))
        let overlap = try parts.entry(parts.shift(39600, 54000))
        #expect(throws: DomainValidationError.invalidValue("overlapping work shifts")) {
            try parts.calculate([morning, overlap])
        }
        #expect(throws: DomainValidationError.invalidValue("overlapping work shifts")) {
            try parts.calculate([overlap, morning])
        }
    }

    @Test func shiftInsideAnotherShiftIsRejected() throws {
        let parts = try Parts()
        let outer = try parts.entry(parts.shift(28800, 57600))
        let inner = try parts.entry(parts.shift(32400, 36000))
        let later = try parts.entry(parts.shift(61200, 64800))
        #expect(throws: DomainValidationError.invalidValue("overlapping work shifts")) {
            try parts.calculate([outer, inner, later])
        }
    }

    @Test func adjacentShiftsAreBothPaid() throws {
        let parts = try Parts()
        let morning = try parts.entry(parts.shift(28800, 43200))
        let afternoon = try parts.entry(parts.shift(43200, 54000))
        let totals = try #require(try parts.calculate([morning, afternoon]).value)
        #expect(totals.paidHours == (try ExactRational(ExactDecimal("7"))))
        #expect(totals.gross.value == (try ExactRational(ExactDecimal("70"))))
    }

    @Test func removedOverlappingShiftIsIgnored() throws {
        let parts = try Parts()
        let morning = try parts.entry(parts.shift(28800, 43200))
        let removed = try parts.entry(parts.shift(39600, 54000, metadata: parts.removed()))
        let totals = try #require(try parts.calculate([morning, removed]).value)
        #expect(totals.paidHours == (try ExactRational(ExactDecimal("4"))))
    }

    @Test func zeroLengthShiftInsideAnotherShiftDoesNotOverlap() throws {
        let parts = try Parts()
        let morning = try parts.entry(parts.shift(28800, 43200))
        let instant = try parts.entry(parts.shift(32400, 32400))
        let totals = try #require(try parts.calculate([morning, instant]).value)
        #expect(totals.paidHours == (try ExactRational(ExactDecimal("4"))))
    }

    // F483
    @Test func fractionalSecondTimestampsPayExactMilliseconds() throws {
        let parts = try Parts()
        let entry = try parts.entry(parts.shift(800_000_000.1, 800_028_800.3))
        let totals = try #require(try parts.calculate([entry]).value)
        // 28800.2 seconds is 288002/36000 hours, paid at 10 per hour.
        #expect(
            totals.paidHours
                == (try ExactRational(ExactDecimal("288002")).divided(by: ExactRational(ExactDecimal("36000")))))
        #expect(
            totals.gross.value
                == (try ExactRational(ExactDecimal("2880020")).divided(by: ExactRational(ExactDecimal("36000")))))
    }

    @Test(arguments: [0.00001, 0.00005, 0.0004])
    func spanBelowHalfAMillisecondPaysZeroHours(_ span: TimeInterval) throws {
        let parts = try Parts()
        let entry = try parts.entry(parts.shift(0, span))
        let totals = try #require(try parts.calculate([entry]).value)
        #expect(totals.paidHours == .zero)
        #expect(totals.gross.value == .zero)
    }

    @Test func spanOfMoreThanHalfAMillisecondRoundsToOneMillisecond() throws {
        let parts = try Parts()
        let entry = try parts.entry(parts.shift(0, 0.0006))
        let totals = try #require(try parts.calculate([entry]).value)
        #expect(
            totals.paidHours
                == (try ExactRational(ExactDecimal("0.001")).divided(by: ExactRational(ExactDecimal("3600")))))
    }

    @Test func unpaidBreakNoiseDoesNotLeakIntoPaidTime() throws {
        let parts = try Parts()
        // 0.1 + 0.2 is not exactly 0.3 in binary; one hour minus that break is 3599.7 seconds.
        let entry = try parts.entry(parts.shift(0, 3600, breakSeconds: 0.1 + 0.2))
        let totals = try #require(try parts.calculate([entry]).value)
        #expect(
            totals.paidHours
                == (try ExactRational(ExactDecimal("3599.7")).divided(by: ExactRational(ExactDecimal("3600")))))
    }

    @Test func overtimeEqualToTheFractionalPaidSecondsIsAccepted() throws {
        let parts = try Parts(overtime: "2")
        let entry = try parts.entry(parts.shift(800_000_000.1, 800_028_800.3), overtime: "28800.2")
        let totals = try #require(try parts.calculate([entry]).value)
        // All paid time is overtime at multiplier 2: 28800.2 / 3600 * 2 * 10.
        #expect(
            totals.gross.value
                == (try ExactRational(ExactDecimal("576004")).divided(by: ExactRational(ExactDecimal("3600")))))
    }

    @Test func overtimeAboveTheFractionalPaidSecondsIsRejected() throws {
        let parts = try Parts(overtime: "2")
        let entry = try parts.entry(parts.shift(800_000_000.1, 800_028_800.3), overtime: "28800.201")
        #expect(throws: DomainValidationError.outOfRange("overtime seconds")) { try parts.calculate([entry]) }
    }

    // F807
    @Test func twoEntriesAggregateHoursGrossAndNet() throws {
        let parts = try Parts(deduction: "0.2")
        let first = try parts.entry(parts.shift(28800, 32400))
        let second = try parts.entry(parts.shift(36000, 43200))
        let totals = try #require(try parts.calculate([first, second]).value)
        #expect(totals.paidHours == (try ExactRational(ExactDecimal("3"))))
        #expect(totals.gross.value == (try ExactRational(ExactDecimal("30"))))
        #expect(totals.net.value == (try ExactRational(ExactDecimal("24"))))
    }

    @Test func foreignRateIsConvertedBeforeTheUserDeduction() throws {
        let basis = try PayBasis.hourly(Money("10", currency: .eur))
        let parts = try Parts(basis: basis, deduction: "0.1")
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
            provenance: RateProvenance(source: "Synthetic", date: parts.base.day))
        let entry = try parts.entry(parts.shift(0, 10800))
        let result = try parts.calculate([entry], rates: [rate])
        let totals = try #require(result.value)
        // 3 hours at 10 EUR is 30 EUR, which is 33 USD at 1.1, and 29.7 USD after a deduction of 0.1.
        #expect(totals.gross.value == (try ExactRational(ExactDecimal("33"))))
        #expect(totals.net.value == (try ExactRational(ExactDecimal("29.7"))))
        #expect(result.gaps.isEmpty)
    }

    // F488
    private struct QuantityCase: Sendable, CustomTestStringConvertible {
        let name: String
        let piece: Bool
        let fixed: Bool
        let overtime: String
        let pieces: String
        let periods: String
        let error: DomainValidationError?
        var testDescription: String { name }
    }

    private static let quantityCases: [QuantityCase] = [
        .init(
            name: "piece pay without pieces", piece: true, fixed: false, overtime: "0", pieces: "0", periods: "0",
            error: .invalidValue("piece count")),
        .init(
            name: "fixed pay without periods", piece: false, fixed: true, overtime: "0", pieces: "0", periods: "0",
            error: .invalidValue("fixed pay periods")),
        .init(
            name: "hourly pay with pieces", piece: false, fixed: false, overtime: "0", pieces: "3", periods: "0",
            error: .invalidValue("unused work quantity")),
        .init(
            name: "hourly pay with periods", piece: false, fixed: false, overtime: "0", pieces: "0", periods: "1",
            error: .invalidValue("unused work quantity")),
        .init(
            name: "fixed pay with pieces", piece: false, fixed: true, overtime: "0", pieces: "2", periods: "1",
            error: .invalidValue("unused work quantity")),
        .init(
            name: "fixed pay with overtime", piece: false, fixed: true, overtime: "60", pieces: "0", periods: "1",
            error: .invalidValue("unused work quantity")),
        .init(
            name: "piece pay with periods", piece: true, fixed: false, overtime: "0", pieces: "2", periods: "1",
            error: .invalidValue("unused work quantity")),
        .init(
            name: "piece pay with overtime", piece: true, fixed: false, overtime: "60", pieces: "2", periods: "0",
            error: .invalidValue("unused work quantity")),
        .init(
            name: "piece pay with pieces", piece: true, fixed: false, overtime: "0", pieces: "2", periods: "0",
            error: nil),
        .init(
            name: "fixed pay with periods", piece: false, fixed: true, overtime: "0", pieces: "0", periods: "1",
            error: nil),
        .init(
            name: "hourly pay with overtime only", piece: false, fixed: false, overtime: "60", pieces: "0",
            periods: "0", error: nil),
    ]

    @Test(arguments: quantityCases) private func quantitiesMustMatchThePayBasis(_ item: QuantityCase) throws {
        let money = try Money("10", currency: .usd)
        let basis: PayBasis = item.piece ? .piece(money, unitName: "item") : item.fixed ? .fixed(money) : .hourly(money)
        let parts = try Parts(basis: basis)
        let entry = try parts.entry(
            parts.shift(0, 3600), overtime: item.overtime, pieces: item.pieces, periods: item.periods)
        if let error = item.error {
            #expect(throws: error) { try parts.calculate([entry]) }
        } else {
            #expect(try parts.calculate([entry]).value != nil)
        }
    }
}
