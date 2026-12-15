import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiPresentation
@testable import VeyrandiUI

@Suite("Native transaction search")
struct NativeTransactionQuerySearchTests {
    @Test("Search gives the investigated results, or nil when the query is not valid for the book")
    func search() async throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        let locale = Locale(identifier: "en_US")
        var query = NativeTransactionQuery()
        let expected = try query.investigate(in: book, locale: locale, amountsHidden: false, today: fixture.today)
        let found = try #require(
            await query.search(book: book, locale: locale, hidden: false, today: fixture.today, lifeTime: nil))
        #expect(found.days.map(\.records) == expected.days.map(\.records))
        #expect(query.firstRecord(in: found) == expected.days.first?.records.first?.id)
        query.state = .draft
        #expect(query.firstRecord(in: found) == nil)
        query.state = nil
        query.account = .init(spaceID: SpaceID(), id: fixture.unit.id)
        #expect(
            await query.search(book: book, locale: locale, hidden: false, today: fixture.today, lifeTime: nil) == nil)
    }
}
