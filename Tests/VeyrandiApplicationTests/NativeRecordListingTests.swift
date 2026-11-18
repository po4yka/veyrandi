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
        // Transfer 100 with a fee of 2 from Source to Destination, on the opening day.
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

    @Test func theCSVHasOneQuotedRowPerRecordAndAccount() throws {
        let csv = try NativeRecordListing.csv(book.events, book: book)
        // The share sheet writes this text as a CSV file, so it starts with the mark that Excel needs.
        #expect(Data(csv.utf8).starts(with: NativeCSVCell.byteOrderMark))
        let rows = csv.dropFirst().split(separator: "\n").map(String.init)
        #expect(rows.first == #""Date","Account","Amount","Currency","Payee","Category","Note""#)
        #expect(rows.count == 3)
        #expect(rows.contains(#""2026-09-24","[text] Source","-102","EUR","","","""#))
        #expect(rows.contains(#""2026-09-24","[text] Destination","100","EUR","","","""#))
    }
}
