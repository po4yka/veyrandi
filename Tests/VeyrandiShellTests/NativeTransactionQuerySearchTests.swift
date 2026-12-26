import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiPresentation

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
    @Test("Records to link start with the linked ones, then the trip dates, then the newest days")
    func linkGroups() async throws {
        let fixture = try TransactionQueryFixture()
        let book = try fixture.book()
        let october = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 10, day: 1), end: FinancialDate(year: 2026, month: 10, day: 5))
        func groups(
            _ text: String = "", linked: Set<UUID> = [], dates: FinancialDateRange? = nil, hidden: Bool = false
        ) async throws -> NativeRecordLinkGroups {
            var query = NativeTransactionQuery()
            query.text = text
            return try #require(
                await NativeRecordLinkQuery(query: query, linked: linked, dates: dates).search(
                    book: book, locale: Locale(identifier: "en_US"), hidden: hidden, today: fixture.today,
                    lifeTime: nil))
        }

        let plain = try await groups()
        #expect(plain.linked.isEmpty && plain.insideDates.isEmpty)
        #expect(plain.others.map(\.date.month) == [10, 9])
        #expect(plain.others.map(\.records.count) == [1, 2])

        let linked: Set = [fixture.expense.id.rawValue, UUID()]
        let trip = try await groups(linked: linked, dates: october)
        #expect(trip.linked.map(\.id) == [fixture.expense.id])
        #expect(trip.insideDates.flatMap(\.records).map(\.id) == [fixture.future.id])
        #expect(trip.others.flatMap(\.records).map(\.id) == [fixture.income.id])

        let linkedInside = try await groups(linked: [fixture.future.id.rawValue], dates: october)
        #expect(linkedInside.linked.map(\.id) == [fixture.future.id])
        #expect(linkedInside.insideDates.isEmpty)

        let found = try await groups("dentist", linked: linked, dates: october)
        #expect(found.linked.isEmpty && found.others.isEmpty)
        #expect(found.insideDates.flatMap(\.records).map(\.id) == [fixture.future.id])
        #expect(try await groups("12.50", linked: linked).linked.map(\.id) == [fixture.expense.id])
        let concealed = try await groups("12.50", linked: linked, hidden: true)
        #expect(concealed.linked.isEmpty && concealed.others.isEmpty)
    }
}
