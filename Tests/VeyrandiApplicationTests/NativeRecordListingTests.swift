import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordListingTests {
    private let fixture: NativeEntryFixture
    private let book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        book = try setup.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant).book
    }

    @Test func aStatementRunsFromTheOpeningToTheBookBalance() throws {
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let statement = try NativeRecordListing.statement(unit, book: book, through: fixture.day)
        #expect(statement.opening == (try Money("500", currency: .eur)))
        #expect(statement.lines.map(\.amount) == [try Money("-102", currency: .eur)])
        #expect(statement.lines.map(\.balance) == [try Money("398", currency: .eur)])
        #expect(statement.closing == (try Money("398", currency: .eur)))
        let balance = try book.balance(for: unit, asOf: fixture.day)
        #expect(balance.basis == .anchored(statement.closing))
    }

    @Test func aStatementCountsArchivedRecordsLikeTheBookBalance() throws {
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let transfer = try #require(book.events.first)
        let metadata = try RecordMetadata(
            spaceID: fixture.space, revision: transfer.metadata.revision, createdAt: transfer.metadata.createdAt,
            updatedAt: transfer.metadata.updatedAt, state: .archived)
        let archived = try LedgerEvent(
            id: transfer.id, metadata: metadata, dates: transfer.dates, content: transfer.content)
        let archivedBook = try LedgerBook(
            spaceID: fixture.space, accounts: book.accounts, units: book.units, openings: book.openings,
            events: [archived])
        let statement = try NativeRecordListing.statement(unit, book: archivedBook, through: fixture.day)
        #expect(statement.lines.map(\.event.id) == [transfer.id])
        let balance = try archivedBook.balance(for: unit, asOf: fixture.day)
        #expect(balance.basis == .anchored(statement.closing))
        let balances = try archivedBook.balances(asOf: fixture.day)
        #expect(balances.first { $0.unit == unit }?.basis == .anchored(statement.closing))
    }

    @Test func onlyTheDebitedUnitShowsTheTransferFeeAllocation() throws {
        let transfer = try fixture.transfer()
        let fee = try #require(transfer.components.first { $0.purpose == .fee })
        let part = try ClassificationSplit(
            metadata: fee.metadata, component: .init(spaceID: fixture.space, id: fee.id),
            amount: fee.amount, note: "Source bank fee")
        let event = try LedgerEvent(
            metadata: transfer.metadata, dates: transfer.dates,
            content: .init(components: transfer.components, movements: transfer.movements, classifications: [part]))
        let classified = try LedgerBook(
            spaceID: fixture.space, accounts: book.accounts, units: book.units, openings: book.openings, events: [event]
        )
        let debit = try NativeRecordListing.statement(
            fixture.sourceOpening.accountUnit, book: classified, through: fixture.day)
        let credit = try NativeRecordListing.statement(
            fixture.destinationOpening.accountUnit, book: classified, through: fixture.day)
        #expect(debit.lines.first?.classifications == [part])
        #expect(credit.lines.first?.classifications == [])
        #expect(debit.lines.first?.movements.count == 2)
        #expect(credit.lines.first?.movements.count == 1)
    }

    @Test func aStatementBeforeTheOpeningIsRefused() throws {
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let opening = try #require(book.openings.first { $0.accountUnit.id == unit.id })
        #expect(throws: DomainValidationError.outOfRange("statement date")) {
            try NativeRecordListing.statement(unit, book: book, through: opening.date.adding(days: -1))
        }
    }

    @Test func theCSVKeepsBothTransferLegsAndTheFeeSeparate() throws {
        let result = try NativeRecordCSV.encode(book.events.map(\.id), book: book)
        #expect(result.data.starts(with: NativeCSVCell.byteOrderMark))
        let table = try NativeBankFileReader.read(result.data, fileName: "Records.csv")
        let rows = table.sheets[0].rows
        #expect(rows.count == 3)
        #expect(rows.map { $0[1] } == ["transferPrincipal", "transferPrincipal", "fee"])
        #expect(rows.map { $0[2] } == ["-100", "100", "-2"])
        #expect(rows.map { $0[4] } == ["[text] Source", "[text] Destination", "[text] Source"])
        #expect(rows.allSatisfy { $0[0] == "2026-09-24" && $0[3] == "EUR" })
        #expect(Set(rows.map { $0[8] }).count == 1)
        #expect(rows[0][9] == rows[1][9] && rows[1][9] != rows[2][9])
        #expect(Set(rows.map { $0[10] }).count == 3)
        #expect(rows.map { $0[15] } == ["100", "", "2"])
        #expect(rows.map { $0[16] } == ["EUR", "", "EUR"])
    }

    @Test func aMissingOrDuplicateRecordCannotProduceAPartialFile() throws {
        let id = try #require(book.events.first?.id)
        #expect(throws: DomainValidationError.conflict) { try NativeRecordCSV.encode([id, .init()], book: book) }
        #expect(throws: DomainValidationError.conflict) { try NativeRecordCSV.encode([id, id], book: book) }
    }
}
