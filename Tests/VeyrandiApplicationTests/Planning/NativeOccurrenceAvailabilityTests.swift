import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native occurrence companions")
struct NativeOccurrenceAvailabilityTests {
    private struct Context {
        let fixture: NativeEntryFixture
        let plan: EntityID<RepeatingPayment>
        var book: LedgerBook
        var clock: Date

        init() throws {
            fixture = try NativeEntryFixture()
            clock = fixture.instant
            book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: clock).book
            let input = try NativeRepeatingPaymentInput(
                spaceID: fixture.space, name: "Rent", amount: Money("40", currency: .eur), isEstimate: false,
                account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: nil, note: nil,
                schedule: .monthly(every: 1, day: 1), missingDay: .lastValidDay,
                start: FinancialDate(year: 2026, month: 10, day: 1), timeZoneIdentifier: "UTC")
            plan = input.id
            try apply(NativeOccurrenceCommands.save(input, read: fixture.read(book), stamp: stamp()).command)
        }

        var read: FinancialEngineRead { get throws { try fixture.read(book) } }

        mutating func stamp() -> NativeOccurrenceStamp {
            clock = clock.addingTimeInterval(60)
            return .init(operationID: UUID(), deviceID: fixture.device, instant: clock)
        }

        mutating func apply(_ command: LedgerCommand) throws {
            book = try book.applying(command, at: clock).book
        }

        func day(_ month: Int, _ day: Int) throws -> FinancialDate {
            try FinancialDate(year: 2026, month: month, day: day)
        }

        func payment(_ month: Int = 10) throws -> NativeOccurrence {
            try #require(
                try NativeOccurrenceAgenda.occurrence(plan: plan, slot: day(month, 1), in: book, asOf: day(10, 1)))
        }
    }

    @Test("Rules and upcoming payments list the plan; a last day gives nothing")
    func rulesAndUpcoming() throws {
        let context = try Context()
        let today = try context.day(10, 1)
        let rows = NativeOccurrenceAgenda.rulesIfAvailable(in: context.book, asOf: today)
        let row = try #require(rows.first)
        #expect(rows.map(\.name) == ["Rent"])
        let upcoming = NativeOccurrenceAgenda.upcomingIfAvailable(of: row, in: context.book, asOf: today)
        #expect(upcoming.allSatisfy { $0.plan == context.plan })
        #expect(!upcoming.isEmpty)
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        let throwing = { try NativeOccurrenceAgenda.rules(in: context.book, asOf: last) }
        #expect(throws: (any Error).self) { try throwing() }
        #expect(NativeOccurrenceAgenda.rulesIfAvailable(in: context.book, asOf: last) == [])
        #expect(NativeOccurrenceAgenda.upcomingIfAvailable(of: row, in: context.book, asOf: last) == [])
    }

    @Test("An occurrence is found by plan and slot; an unknown plan gives nothing")
    func occurrence() throws {
        let context = try Context()
        let today = try context.day(10, 1)
        let found = NativeOccurrenceAgenda.occurrenceIfAvailable(
            plan: context.plan, slot: today, in: context.book, asOf: today)
        #expect(found == (try context.payment()))
        #expect(
            NativeOccurrenceAgenda.occurrenceIfAvailable(
                plan: EntityID<RepeatingPayment>(), slot: today, in: context.book, asOf: today) == nil)
    }

    @Test("An approved payment gives a receipt, links and candidates; an unsaved one gives nothing")
    func approval() throws {
        var context = try Context()
        let before = context.book
        let due = try context.payment()
        let prepared = try NativeOccurrenceCommands.approve(due, read: context.read, stamp: context.stamp())
        let unsaved = try context.read
        #expect(NativeOccurrenceApproval.receiptIfAvailable(of: prepared, before: before, after: unsaved) == nil)
        try context.apply(prepared.command)
        let saved = try context.read
        let receipt = try #require(
            NativeOccurrenceApproval.receiptIfAvailable(of: prepared, before: before, after: saved))
        let links = NativeOccurrenceAgenda.paymentsIfAvailable(of: receipt.record, in: context.book)
        #expect(links.count == 1)
        #expect(NativeOccurrenceAgenda.paymentsIfAvailable(of: EntityID<LedgerEvent>(), in: context.book) == [])
        let next = try context.payment(11)
        let candidates = NativeOccurrenceAgenda.linkCandidatesIfAvailable(for: next, in: context.book)
        #expect(candidates.isEmpty)
    }

    @Test("The edit input of a plan is read; an unknown plan gives nothing")
    func editInput() throws {
        let context = try Context()
        let input = try #require(NativeOccurrenceCommands.editInputIfAvailable(context.plan, in: context.book))
        #expect(input.name == "Rent")
        #expect(NativeOccurrenceCommands.editInputIfAvailable(EntityID<RepeatingPayment>(), in: context.book) == nil)
    }
}
