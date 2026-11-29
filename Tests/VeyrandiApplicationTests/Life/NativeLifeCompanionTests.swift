import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeLifeCompanionTests {
    let fixture: NativePurchaseFixture
    var instant: Date { fixture.entry.instant }

    init() throws { fixture = try NativePurchaseFixture() }

    func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic life owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    func hourly(from day: FinancialDate) throws -> NativeJobTerms {
        try .init(
            starts: day,
            definition: .init(
                basis: .hourly(fixture.money("10.00")),
                adjustments: .init(overtimeMultiplier: ExactDecimal("1.5"), userDeductionRate: ExactDecimal("0.1"))))
    }

    func shift(_ day: Int, from start: Int, to end: Int) throws -> NativeShiftDetails {
        func clock(_ hour: Int) -> Date {
            var parts = DateComponents(year: 2026, month: 9, day: day, hour: hour)
            parts.timeZone = TimeZone(identifier: "UTC")
            return Calendar(identifier: .gregorian).date(from: parts) ?? .distantPast
        }
        return try .init(
            day: fixture.day(9, day), startedAt: clock(start), endedAt: clock(end), overtimeSeconds: .zero)
    }

    @Test func warrantySummaryMatchesTheThrowingFunction() throws {
        let (ledger, _) = try fixture.book([])
        var item = NativeOwnedItem(name: "Kettle", createdAt: instant)
        item.warranty = .init(starts: try fixture.day(9, 1), expires: try fixture.day(9, 24), conditions: "Store terms")
        let cutoff = try fixture.day(9, 20)
        let expected = try NativeOwnedItems.warrantySummary(item, read: read(ledger), cutoff: cutoff)
        let summary = NativeOwnedItems.warrantySummaryIfAvailable(item, read: try read(ledger), cutoff: cutoff)
        #expect(summary != nil)
        #expect(summary?.status == expected?.status)
        #expect(summary?.daysRemaining == expected?.daysRemaining)
    }

    @Test func reminderRequestsMatchTheThrowingFunction() throws {
        var item = NativeOwnedItem(name: "Kettle", createdAt: instant)
        item.warranty = .init(
            starts: try fixture.day(9, 1), expires: try fixture.day(9, 24), conditions: "Store terms",
            reminderDaysBefore: 14)
        let book = NativeLifeBook(ownedItems: [item])
        let today = try fixture.day(9, 1)
        let expected = try NativeOwnedItems.reminderRequests(book, today: today)
        let requests = NativeOwnedItems.reminderRequestsIfAvailable(book, today: today)
        #expect(requests?.map(\.day) == expected.map(\.day))
        #expect(requests?.map(\.daysLeft) == expected.map(\.daysLeft))
    }

    @Test func habitSummaryMatchesTheThrowingFunction() throws {
        let (ledger, _) = try fixture.book([])
        let habit = NativeHabit(
            name: "Coffee", schedule: .daily(every: 1), starts: try fixture.day(9, 1), currency: .eur,
            createdAt: instant)
        let cutoff = try fixture.day(9, 5)
        let expected = try NativeHabitRecords.summary(habit, read: read(ledger), cutoff: cutoff)
        let summary = NativeHabitRecords.summaryIfAvailable(habit, read: try read(ledger), cutoff: cutoff)
        #expect(summary != nil)
        #expect(String(describing: summary) == String(describing: Optional(expected)))
    }

    @Test func workSummaryMatchesTheThrowingFunctionAndRefusesAShiftWithoutTerms() throws {
        let (ledger, _) = try fixture.book([])
        var job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(from: fixture.day(9, 1))], createdAt: instant)
        job.shifts = [.init(details: try shift(10, from: 8, to: 16))]
        let cutoff = try fixture.day(9, 30)
        let expected = try NativeWorkRecords.summary(job, read: read(ledger), cutoff: cutoff)
        let summary = try #require(NativeWorkRecords.summaryIfAvailable(job, read: read(ledger), cutoff: cutoff))
        #expect(summary.net == expected.net)
        #expect(summary.gross == expected.gross)
        job.terms = []
        #expect(NativeWorkRecords.summaryIfAvailable(job, read: try read(ledger), cutoff: cutoff) == nil)
    }

    @Test func purchaseHoursMatchTheThrowingFunction() throws {
        let day = try fixture.day(9, 10)
        let job = NativeJob(
            name: "Cafe", currency: .eur, terms: [try hourly(from: fixture.day(9, 1))], createdAt: instant)
        let price = try fixture.money("90.00")
        let expected = try NativeWorkRecords.purchaseHours(for: price, job: job, on: day)
        #expect(NativeWorkRecords.purchaseHoursIfAvailable(for: price, job: job, on: day) == expected)
    }

    @Test func weekendReadMatchesTheThrowingFunction() throws {
        let saturday = try fixture.day(9, 26)
        let sunday = try fixture.day(9, 27)
        let (book, _) = try fixture.book([
            .init(amount: "20.00", day: saturday, category: fixture.shopping)
        ])
        let read = try fixture.entry.read(book)
        let window = NativeWeekendWindow(name: "Any", dates: try FinancialDateRange(start: saturday, end: sunday))
        let expected = try #require(
            try NativeWeekendSpending.read(window, read: read, today: sunday, currency: .eur))
        let spending = NativeWeekendSpending.readIfAvailable(
            window, read: read, today: sunday, currency: .eur, rates: [])
        #expect(spending?.recorded == expected.recorded)
        #expect(spending?.recorded == (try fixture.money("20.00")))
    }

    @Test func trashEventsMatchTheThrowingFunctionAndRefuseAnEmptySelection() throws {
        let (book, events) = try fixture.book([.init(amount: "20.00", day: try fixture.day(9, 26))])
        let selected = [ScopedReference<LedgerEvent>(spaceID: book.spaceID, id: events[0])]
        let operation = UUID()
        let device = fixture.entry.device
        let expected = try NativeRecordActions.trash(
            selected, book: book, deviceID: device, operationID: operation, at: instant)
        let command = NativeRecordActions.trashEventsIfAvailable(
            selected, book: book, deviceID: device, operationID: operation, at: instant)
        #expect(command == expected)
        #expect(
            NativeRecordActions.trashEventsIfAvailable(
                [], book: book, deviceID: device, operationID: operation, at: instant) == nil)
    }
}
