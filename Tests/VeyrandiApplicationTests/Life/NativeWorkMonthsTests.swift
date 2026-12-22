import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeWorkMonthsTests {
    let fixture: NativePurchaseFixture
    var instant: Date { fixture.entry.instant }

    init() throws { fixture = try NativePurchaseFixture() }

    func clock(_ month: Int, _ day: Int, _ hour: Int) -> Date {
        var parts = DateComponents(year: 2026, month: month, day: day, hour: hour)
        parts.timeZone = TimeZone(identifier: "UTC")
        return Calendar(identifier: .gregorian).date(from: parts) ?? .distantPast
    }

    func hourly(from month: Int) throws -> NativeJobTerms {
        try .init(
            starts: fixture.day(month, 1),
            definition: .init(basis: .hourly(fixture.money("10")), adjustments: .init()))
    }

    func shift(_ month: Int, _ day: Int, hours: Int) throws -> NativeShift {
        .init(
            details: try .init(
                day: fixture.day(month, day), startedAt: clock(month, day, 8), endedAt: clock(month, day, 8 + hours)))
    }

    func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic life owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    func link(_ id: EntityID<LedgerEvent>, in book: LedgerBook) throws -> NativeLifeRecordLink {
        let event = try #require(book.events.first { $0.id == id })
        return .init(event: event.id, component: event.components[0].id)
    }

    @Test func eachMonthShowsEstimateReceivedAndTheirDifferenceNewestFirst() throws {
        let (book, ids) = try fixture.book([
            .init(amount: "70.00", day: fixture.day(9, 20), purpose: .income),
            .init(amount: "25.00", day: fixture.day(8, 15), purpose: .income),
        ])
        let job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(from: 8)],
            shifts: [try shift(9, 10, hours: 8), try shift(8, 5, hours: 4)],
            receipts: [try link(ids[0], in: book), try link(ids[1], in: book)], createdAt: instant)
        let months = NativeWorkRecords.months(job, read: try read(book), cutoff: try fixture.day(9, 30))
        #expect(months.map(\.id) == [202609, 202608])
        #expect(months[0].estimate == (try fixture.money("80.00")))
        #expect(months[0].received == (try fixture.money("70.00")))
        #expect(months[0].difference == (try fixture.money("-10.00")))
        #expect(months[1].estimate == (try fixture.money("40.00")))
        #expect(months[1].difference == (try fixture.money("-15.00")))
    }

    @Test func aMonthWithOnlyAShiftHasNothingReceived() throws {
        let (book, _) = try fixture.book([])
        let job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(from: 9)], shifts: [try shift(9, 10, hours: 2)],
            createdAt: instant)
        let months = NativeWorkRecords.months(job, read: try read(book), cutoff: try fixture.day(9, 30))
        #expect(months.count == 1)
        #expect(months[0].received == Money(.zero, currency: .eur))
        #expect(months[0].difference == (try fixture.money("-20.00")))
    }

    @Test func missingPayTermsMakeTheEstimateUnavailableNotZero() throws {
        let (book, _) = try fixture.book([])
        var job = NativeJob(name: "Cafe", currency: .eur, terms: [try hourly(from: 9)], createdAt: instant)
        job.shifts = [try shift(9, 2, hours: 2)]
        job.terms = [try hourly(from: 10)]
        let months = NativeWorkRecords.months(job, read: try read(book), cutoff: try fixture.day(9, 30))
        #expect(months.count == 1)
        #expect(months[0].estimate == nil)
        #expect(months[0].difference == nil)
    }

    @Test func otherCurrencyReceiptsAndFutureMonthsAreLeftOut() throws {
        let (book, ids) = try fixture.book([
            .init(amount: "70.00", day: fixture.day(9, 20), purpose: .income, currency: .usd),
            .init(amount: "30.00", day: fixture.day(10, 5), purpose: .income),
        ])
        let job = NativeJob(
            name: "Cafe", currency: .eur, receipts: [try link(ids[0], in: book), try link(ids[1], in: book)],
            createdAt: instant)
        let months = NativeWorkRecords.months(job, read: try read(book), cutoff: try fixture.day(9, 30))
        #expect(months.isEmpty)
    }

    @Test func receiptsOnTheEdgeOfTwoMonthsStayInTheirOwnMonth() throws {
        let (book, ids) = try fixture.book([
            .init(amount: "70.00", day: fixture.day(8, 31), purpose: .income),
            .init(amount: "25.00", day: fixture.day(9, 1), purpose: .income),
        ])
        let job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(from: 8)],
            receipts: [try link(ids[0], in: book), try link(ids[1], in: book)], createdAt: instant)
        let months = NativeWorkRecords.months(job, read: try read(book), cutoff: try fixture.day(9, 30))
        #expect(months.map(\.id) == [202609, 202608])
        #expect(months.map(\.received) == [try fixture.money("25.00"), try fixture.money("70.00")])
        #expect(months.map(\.estimate) == [try fixture.money("0"), try fixture.money("0")])
    }

    @Test func swappingTwoJobsChangesTheirOrderInTheBook() throws {
        let first = NativeJob(name: "First", currency: .eur, createdAt: instant)
        let second = NativeJob(name: "Second", currency: .eur, createdAt: instant)
        var book = NativeLifeBook(jobs: [first, second])
        try book.swapJobs(second.id, first.id)
        #expect(book.jobs.map(\.name) == ["Second", "First"])
        #expect(throws: DomainValidationError.missingReference("job")) {
            try book.swapJobs(first.id, EntityID<Job>())
        }
    }
}
