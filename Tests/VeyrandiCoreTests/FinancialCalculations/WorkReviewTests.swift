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

        func calculate(_ entries: [WorkPayEntry], reporting: Currency = .usd) throws
            -> FinancialCalculationResult<WorkPayTotals>
        {
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day, reportingCurrency: reporting)
            return try LifeCalculationEngine.work(
                WorkPayRead(context: context, job: job, terms: [terms], entries: entries),
                currentReadBasis: base.basis)
        }

        func removed() throws -> RecordMetadata {
            try RecordMetadata(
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
}
