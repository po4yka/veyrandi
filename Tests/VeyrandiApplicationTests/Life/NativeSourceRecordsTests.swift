import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Source records for jobs, habits, and owned items")
struct NativeSourceRecordsTests {
    private let fixture: NativeEntryFixture
    private var book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func day(_ value: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: value) }

    private func event(
        _ amount: String, purpose: ComponentPurpose, on date: FinancialDate, recorded: Date? = nil,
        payee: Counterparty? = nil, note: String? = nil
    ) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let money = try Money(amount, currency: .eur)
        let component = try EventComponent(
            metadata: metadata, purpose: purpose, amount: money,
            counterparty: payee.map { .init(spaceID: fixture.space, id: $0.id) })
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.sourceUnit,
            amount: purpose == .income ? money : money.negated())
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: date, recordedAt: recorded ?? fixture.instant),
            content: .init(
                components: [component], movements: [movement], annotations: .init(note: note)))
    }

    private func add(_ operations: [LedgerCommandOperation], _ digest: String) throws -> LedgerBook {
        try book.applying(fixture.command(digest, operations), at: fixture.instant).book
    }

    @Test("Income matches income components only, and expense matches expenses and fees")
    func purposes() {
        #expect(NativeSourceRecords.purposes(for: .income) == [.income])
        #expect(NativeSourceRecords.purposes(for: .expense) == [.expense, .fee])
    }

    @Test("Sources are the newest eligible components first, and skip trashed, future, and other-currency records")
    func eligibleAndOrdered() throws {
        let older = try event("10", purpose: .expense, on: day(10))
        let newer = try event("20", purpose: .fee, on: day(20))
        let sameDayLater = try event(
            "30", purpose: .expense, on: day(20), recorded: fixture.instant.addingTimeInterval(60))
        let future = try event("40", purpose: .expense, on: day(28))
        let removed = try event("50", purpose: .expense, on: day(15))
        let salary = try event("60", purpose: .income, on: day(12))
        let added = try add([older, newer, sameDayLater, future, removed, salary].map { .event($0) }, "rows")
        let trash = try NativeRecordActions.trash(
            [.init(spaceID: fixture.space, id: removed.id)], book: added, deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant.addingTimeInterval(60))
        let ledger = try added.applying(trash, at: fixture.instant.addingTimeInterval(60)).book
        let today = try day(25)
        let expenses = NativeSourceRecords.sources(in: ledger, currency: .eur, purpose: .expense, today: today)
        let expected = try [eur("30"), eur("20"), eur("10")]
        #expect(expenses.map(\.component.amount) == expected)
        #expect(expenses.map(\.id) == expenses.map(\.component.id))
        let income = NativeSourceRecords.sources(in: ledger, currency: .eur, purpose: .income, today: today)
        let salary60 = try eur("60")
        #expect(income.map(\.component.amount) == [salary60])
        #expect(NativeSourceRecords.sources(in: ledger, currency: .usd, purpose: .expense, today: today).isEmpty)
    }

    @Test("The limit stops the list at the newest components")
    func limit() throws {
        let rows = try (1...5).map { try event("\($0)", purpose: .expense, on: day($0)) }
        let ledger = try add(rows.map { .event($0) }, "rows")
        let found = NativeSourceRecords.sources(
            in: ledger, currency: .eur, purpose: .expense, today: try day(30), limit: 2)
        let newest = try [eur("5"), eur("4")]
        #expect(found.map(\.component.amount) == newest)
    }

    @Test("The title is the payee name, else the note, else empty")
    func title() throws {
        let payee = try Counterparty(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant), name: "Synthetic Employer")
        let withPayee = try event("1", purpose: .income, on: day(1), payee: payee, note: "ignored")
        let withNote = try event("2", purpose: .income, on: day(2), note: "Bonus")
        let bare = try event("3", purpose: .income, on: day(3))
        let ledger = try add([.counterparty(payee), .event(withPayee), .event(withNote), .event(bare)], "titles")
        #expect(NativeSourceRecords.title(of: withPayee, in: ledger) == "Synthetic Employer")
        #expect(NativeSourceRecords.title(of: withNote, in: ledger) == "Bonus")
        #expect(NativeSourceRecords.title(of: bare, in: ledger).isEmpty)
        #expect(NativeSourceRecords.payee(of: withPayee, in: ledger) == "Synthetic Employer")
        #expect(NativeSourceRecords.payee(of: withNote, in: ledger) == nil)
    }
}
