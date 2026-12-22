import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeWorkRecordsEdgeTests {
    let fixture: NativePurchaseFixture
    var instant: Date { fixture.entry.instant }

    init() throws { fixture = try NativePurchaseFixture() }

    private func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic work owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    private func clock(_ day: Int, _ hour: Int) throws -> Date {
        var parts = DateComponents(year: 2026, month: 9, day: day, hour: hour)
        parts.timeZone = TimeZone(identifier: "UTC")
        return try #require(Calendar(identifier: .gregorian).date(from: parts))
    }

    private func hourly(from day: FinancialDate, referenceHours: ExactDecimal? = nil) throws -> NativeJobTerms {
        try .init(
            starts: day,
            definition: .init(
                basis: .hourly(fixture.money("10.00")),
                adjustments: .init(overtimeMultiplier: ExactDecimal("1.5"), userDeductionRate: ExactDecimal("0"))),
            referenceHours: referenceHours)
    }

    private func shift(
        _ day: Int, from start: Int, to end: Int, breakSeconds: TimeInterval = 0, pieces: ExactDecimal = .zero
    ) throws -> NativeShiftDetails {
        try .init(
            day: fixture.day(9, day), startedAt: try clock(day, start), endedAt: try clock(day, end),
            unpaidBreakSeconds: breakSeconds, pieces: pieces)
    }

    private func job(terms: [NativeJobTerms]? = nil) throws -> NativeJob {
        try NativeJob(
            name: "Cafe", currency: .eur, terms: terms ?? [hourly(from: fixture.day(9, 1))], createdAt: instant)
    }

    @Test func shiftsWithABrokenBreakOrNegativeQuantitiesAreNamedProblems() throws {
        let job = try job()
        let longBreak = try shift(10, from: 8, to: 12, breakSeconds: 40_000)
        #expect(NativeWorkRecords.problem(longBreak, in: job) == .unpaidBreak)
        #expect(
            NativeWorkRecords.problem(try shift(10, from: 8, to: 12, pieces: ExactDecimal("-1")), in: job)
                == .quantities)
        #expect(NativeWorkRecords.problem(try shift(10, from: 12, to: 8), in: job) == .span)
        #expect(NativeWorkRecords.problem(try shift(10, from: 8, to: 12), in: job) == nil)
    }

    @Test func activeShiftsListTheNewestFirstAndSkipRemovedOnes() throws {
        var job = try job()
        let early = NativeShift(details: try shift(10, from: 8, to: 12))
        let late = NativeShift(details: try shift(12, from: 8, to: 12))
        let removed = NativeShift(details: try shift(11, from: 8, to: 12), removedAt: instant)
        job.shifts = [early, removed, late]
        #expect(job.activeShifts.map(\.id) == [late.id, early.id])
    }

    @Test func unknownJobsAndShiftsAreRefused() throws {
        let job = try job()
        var book = NativeLifeBook(jobs: [job])
        let unknownJob = EntityID<Job>()
        let details = try shift(10, from: 8, to: 12)
        #expect(throws: DomainValidationError.missingReference("job")) {
            try book.recordShift(details, jobID: unknownJob)
        }
        #expect(throws: DomainValidationError.missingReference("shift")) {
            try book.correctShift(.init(), details: details, jobID: job.id, at: instant)
        }
        #expect(throws: DomainValidationError.missingReference("shift")) {
            try book.setShiftRemoved(.init(), jobID: job.id, at: instant)
        }
        #expect(throws: DomainValidationError.missingReference("job")) {
            try book.linkReceipt(.init(event: .init(), component: .init()), jobID: unknownJob)
        }
    }

    @Test func receiptsLinkAndUnlinkByComponent() throws {
        let job = try job()
        var book = NativeLifeBook(jobs: [job])
        let first = NativeLifeRecordLink(event: .init(), component: .init())
        let second = NativeLifeRecordLink(event: .init(), component: .init())
        try book.linkReceipt(first, jobID: job.id)
        try book.linkReceipt(second, jobID: job.id)
        #expect(book.jobs[0].receipts.map(\.id) == [first.component, second.component])
        try book.unlinkReceipt(first.component, jobID: job.id)
        #expect(book.jobs[0].receipts == [second])
    }

    @Test func aSecondJobCannotLinkIncomeThatAnotherJobLinks() throws {
        let first = try job()
        let second = try job()
        var book = NativeLifeBook(jobs: [first, second])
        let link = NativeLifeRecordLink(event: .init(), component: .init())
        try book.linkReceipt(link, jobID: first.id)
        try book.validate()
        try book.linkReceipt(link, jobID: second.id)
        #expect(throws: DomainValidationError.duplicateIdentity) { try book.validate() }
        try book.unlinkReceipt(link.component, jobID: first.id)
        try book.validate()
        #expect(book.jobs.map(\.receipts) == [[], [link]])
    }

    @Test func aShiftBeforeTheFirstTermsCannotBeSummed() throws {
        let (book, _) = try fixture.book([])
        var job = try job(terms: [hourly(from: fixture.day(9, 20))])
        job.shifts = [.init(details: try shift(10, from: 8, to: 12))]
        #expect(throws: DomainValidationError.missingReference("effective pay terms")) {
            try NativeWorkRecords.summary(job, read: read(book), cutoff: fixture.day(9, 30))
        }
    }

    @Test func termsMustBeOrderedAndHaveAPositiveReferenceHours() throws {
        var unordered = try job()
        unordered.terms = [try hourly(from: fixture.day(9, 10)), try hourly(from: fixture.day(9, 1))]
        #expect(throws: DomainValidationError.invalidState("job terms order")) {
            try NativeLifeBook(jobs: [unordered]).validate()
        }
        let zeroHours = try job(terms: [hourly(from: fixture.day(9, 1), referenceHours: .zero)])
        #expect(throws: DomainValidationError.invalidValue("reference hours")) {
            try NativeLifeBook(jobs: [zeroHours]).validate()
        }
    }

    @Test func receiptSourcesLeaveOutIncomeAlreadyLinkedToTheJob() throws {
        let (book, ids) = try fixture.book([
            .init(amount: "70.00", day: fixture.day(9, 20), purpose: .income),
            .init(amount: "30.00", day: fixture.day(9, 21), purpose: .income),
        ])
        var job = try job()
        let today = try fixture.day(9, 30)
        let all = NativeWorkRecords.receiptSources(for: job, among: [job], in: book, today: today)
        #expect(all.count == 2)
        let taken = try #require(all.first)
        let event = try #require(book.events.first { $0.id == ids[0] })
        job.receipts = [.init(event: event.id, component: taken.component.id)]
        let remaining = NativeWorkRecords.receiptSources(for: job, among: [job], in: book, today: today)
        #expect(remaining.map(\.component.id) == all.map(\.component.id).filter { $0 != taken.component.id })
        let other = try self.job()
        let open = NativeWorkRecords.receiptSources(for: other, among: [job, other], in: book, today: today)
        #expect(open.map(\.component.id) == remaining.map(\.component.id))
    }
}
