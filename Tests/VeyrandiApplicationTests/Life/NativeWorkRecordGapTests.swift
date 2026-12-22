import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeWorkRecordGapTests {
    let fixture: NativePurchaseFixture
    var instant: Date { fixture.entry.instant }

    init() throws { fixture = try NativePurchaseFixture() }

    func clock(_ day: Int, _ hour: Int) -> Date {
        var parts = DateComponents(year: 2026, month: 9, day: day, hour: hour)
        parts.timeZone = TimeZone(identifier: "UTC")
        return Calendar(identifier: .gregorian).date(from: parts) ?? .distantPast
    }

    func terms(_ basis: PayBasis, from day: Int = 1, referenceHours: ExactDecimal? = nil) throws -> NativeJobTerms {
        try .init(
            starts: fixture.day(9, day), definition: .init(basis: basis, adjustments: .init()),
            referenceHours: referenceHours)
    }

    func details(
        _ day: Int = 10, from start: Int = 8, to end: Int = 16, unpaidBreak: TimeInterval = 0,
        overtime: String = "0", pieces: String = "0", periods: String = "0"
    ) throws -> NativeShiftDetails {
        try .init(
            day: fixture.day(9, day), startedAt: clock(day, start), endedAt: clock(day, end),
            unpaidBreakSeconds: unpaidBreak, overtimeSeconds: ExactDecimal(overtime), pieces: ExactDecimal(pieces),
            fixedPeriods: ExactDecimal(periods))
    }

    func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic life owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    @Test func aReceiptLinkIsIdentifiedByItsComponent() {
        let link = NativeLifeRecordLink(event: .init(), component: .init())
        #expect(link.id == link.component)
    }

    @Test func activeShiftsHideRemovedOnesAndListTheNewestFirst() throws {
        let early = NativeShift(details: try details(10))
        let late = NativeShift(details: try details(11))
        let removed = NativeShift(details: try details(12), removedAt: instant)
        let job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try terms(.hourly(fixture.money("10")))],
            shifts: [early, removed, late], createdAt: instant)
        #expect(job.activeShifts.map(\.id) == [late.id, early.id])
    }

    @Test func shiftProblemsNameTheFirstFailingRule() throws {
        let hourly = try terms(.hourly(fixture.money("10")))
        let job = NativeJob(name: "Cafe", currency: .eur, terms: [hourly], createdAt: instant)
        #expect(NativeWorkRecords.problem(try details(unpaidBreak: 99_999), in: job) == .unpaidBreak)
        #expect(NativeWorkRecords.problem(try details(overtime: "99999"), in: job) == .overtime)
        #expect(NativeWorkRecords.problem(try details(overtime: "-1"), in: job) == .quantities)
        #expect(NativeWorkRecords.problem(try details(pieces: "1"), in: job) == .quantities)
        #expect(NativeWorkRecords.problem(try details(10), in: job) == nil)
    }

    @Test func fixedAndPieceTermsAcceptOnlyTheirOwnQuantity() throws {
        let fixed = NativeJob(
            name: "Cafe", currency: .eur, terms: [try terms(.fixed(fixture.money("100")))], createdAt: instant)
        #expect(NativeWorkRecords.problem(try details(periods: "1"), in: fixed) == nil)
        #expect(NativeWorkRecords.problem(try details(periods: "0"), in: fixed) == .quantities)
        #expect(NativeWorkRecords.problem(try details(overtime: "60", periods: "1"), in: fixed) == .quantities)
        let piece = NativeJob(
            name: "Cafe", currency: .eur, terms: [try terms(.piece(fixture.money("2"), unitName: "box"))],
            createdAt: instant)
        #expect(NativeWorkRecords.problem(try details(pieces: "5"), in: piece) == nil)
        #expect(NativeWorkRecords.problem(try details(pieces: "0"), in: piece) == .quantities)
        #expect(NativeWorkRecords.problem(try details(pieces: "5", periods: "1"), in: piece) == .quantities)
    }

    @Test func aShiftBeforeTheFirstTermsStopsTheSummary() throws {
        let (book, _) = try fixture.book([])
        var job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try terms(.hourly(fixture.money("10")), from: 5)],
            createdAt: instant)
        job.shifts = [.init(details: try details(2))]
        let cutoff = try fixture.day(9, 30)
        #expect(throws: DomainValidationError.missingReference("effective pay terms")) {
            try NativeWorkRecords.summary(job, read: read(book), cutoff: cutoff)
        }
    }

    @Test func receiptSourcesSkipIncomeThatAJobAlreadyLinks() throws {
        let day = try fixture.day(9, 20)
        let (book, ids) = try fixture.book([
            .init(amount: "70.00", day: day, purpose: .income), .init(amount: "30.00", day: day, purpose: .income),
        ])
        let first = try #require(book.events.first { $0.id == ids[0] })
        var job = NativeJob(name: "Cafe", currency: .eur, createdAt: instant)
        let all = NativeWorkRecords.receiptSources(
            for: job, among: [job], in: book, today: try fixture.day(9, 30))
        #expect(all.count == 2)
        job.receipts = [.init(event: first.id, component: first.components[0].id)]
        let open = NativeWorkRecords.receiptSources(
            for: job, among: [job], in: book, today: try fixture.day(9, 30))
        #expect(open.map(\.event.id) == all.map(\.event.id).filter { $0 != first.id })
    }

    @Test func shiftEditsOnTheBookNeedAKnownJobAndShift() throws {
        let job = NativeJob(name: "Cafe", currency: .eur, createdAt: instant)
        var book = NativeLifeBook(jobs: [job])
        let shiftDetails = try details()
        try book.recordShift(shiftDetails, jobID: job.id)
        let shiftID = book.jobs[0].shifts[0].id
        let corrected = try details(from: 9, to: 17)
        try book.correctShift(shiftID, details: corrected, jobID: job.id, at: instant)
        #expect(book.jobs[0].shifts[0].details == corrected)
        try book.correctShift(shiftID, details: corrected, jobID: job.id, at: instant)
        #expect(book.jobs[0].shifts[0].corrections.count == 1)
        try book.setShiftRemoved(shiftID, jobID: job.id, at: instant)
        #expect(book.jobs[0].shifts[0].removedAt == instant)
        let unknownJob = EntityID<Job>()
        #expect(throws: DomainValidationError.missingReference("job")) {
            try book.recordShift(shiftDetails, jobID: unknownJob)
        }
        #expect(throws: DomainValidationError.missingReference("shift")) {
            try book.correctShift(.init(), details: corrected, jobID: job.id, at: instant)
        }
        #expect(throws: DomainValidationError.missingReference("shift")) {
            try book.setShiftRemoved(.init(), jobID: job.id, at: nil)
        }
    }

    @Test func termsAndReceiptsAreSavedAndRemovedByIdentity() throws {
        let job = NativeJob(name: "Cafe", currency: .eur, createdAt: instant)
        var book = NativeLifeBook(jobs: [job])
        let later = try terms(.hourly(fixture.money("12")), from: 15)
        let earlier = try terms(.hourly(fixture.money("10")), from: 1)
        try book.saveTerms(later, jobID: job.id)
        try book.saveTerms(earlier, jobID: job.id)
        #expect(book.jobs[0].terms.map(\.id) == [earlier.id, later.id])
        let link = NativeLifeRecordLink(event: .init(), component: .init())
        try book.linkReceipt(link, jobID: job.id)
        #expect(book.jobs[0].receipts == [link])
        try book.unlinkReceipt(link.component, jobID: job.id)
        #expect(book.jobs[0].receipts.isEmpty)
        let unknownJob = EntityID<Job>()
        #expect(throws: DomainValidationError.missingReference("job")) {
            try book.linkReceipt(link, jobID: unknownJob)
        }
        #expect(throws: DomainValidationError.missingReference("job")) {
            try book.unlinkReceipt(link.component, jobID: unknownJob)
        }
    }

    @Test func aJobRefusesTermsOutOfOrderAndNonPositiveReferenceHours() throws {
        var job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                try terms(.hourly(fixture.money("10")), from: 1), try terms(.hourly(fixture.money("12")), from: 5),
            ],
            createdAt: instant)
        try NativeLifeBook(jobs: [job]).validate()
        job.terms.reverse()
        let unordered = NativeLifeBook(jobs: [job])
        #expect(throws: DomainValidationError.invalidState("job terms order")) { try unordered.validate() }
        let zeroHours = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [try terms(.fixed(fixture.money("1600")), referenceHours: .zero)], createdAt: instant)
        let book = NativeLifeBook(jobs: [zeroHours])
        #expect(throws: DomainValidationError.invalidValue("reference hours")) { try book.validate() }
    }
}
