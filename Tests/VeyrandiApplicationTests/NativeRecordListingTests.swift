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

    @Test func aStatementBeforeTheOpeningIsRefused() throws {
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let opening = try #require(book.openings.first { $0.accountUnit.id == unit.id })
        #expect(throws: DomainValidationError.outOfRange("statement date")) {
            try NativeRecordListing.statement(unit, book: book, through: opening.date.adding(days: -1))
        }
    }

    @Test func theCSVHasOneQuotedRowPerRecordAndAccount() throws {
        let csv = try NativeRecordListing.csv(book.events, book: book)
        #expect(Data(csv.utf8).starts(with: NativeCSVCell.byteOrderMark))
        let rows = csv.dropFirst().split(separator: "\n").map(String.init)
        #expect(rows.first == #""Date","Account","Amount","Currency","Payee","Category","Note""#)
        #expect(rows.count == 3)
        #expect(rows.contains(#""2026-09-24","[text] Source","-102","EUR","","","""#))
        #expect(rows.contains(#""2026-09-24","[text] Destination","100","EUR","","","""#))
    }
}
