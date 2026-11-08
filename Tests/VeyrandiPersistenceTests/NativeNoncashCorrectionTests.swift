import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A correction states a new value for the date of one valuation. The original stays in history.
struct NativeNoncashCorrectionTests {
    private func flat(_ fixture: NativeLedgerFixture) throws -> LedgerBook {
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeNoncashInput(spaceID: fixture.space, cutoff: fixture.day, direction: .asset)
        input.name = "Flat"; input.valuationSource = "Agent estimate"
        let prepared = try NativeNoncashPreparation.prepare(
            input, value: Money("1000", currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        return try book.applying(prepared.command, at: fixture.instant).book
    }

    private func correct(
        _ fixture: NativeLedgerFixture, _ book: LedgerBook, value: String, valuation: NoncashValuation? = nil,
        date: FinancialDate? = nil, after seconds: TimeInterval = 60
    ) throws -> NativeNoncashPrepared {
        let source = book.capital.noncash[0]
        var input = NativeNoncashInput(spaceID: fixture.space, cutoff: fixture.day, direction: .asset, source: source)
        input.corrects = valuation ?? source.valuations[0]
        input.valuationSource = "Signed valuation"
        if let date { input.date = date }
        return try NativeNoncashPreparation.prepare(
            input, value: Money(value, currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant.addingTimeInterval(seconds))
    }

    @Test func aCorrectionReplacesTheValueOfItsDateAndKeepsTheOriginal() throws {
        let fixture = try NativeLedgerFixture()
        let book = try flat(fixture)
        let original = book.capital.noncash[0].valuations[0]
        let prepared = try correct(fixture, book, value: "900")
        #expect(prepared.corrected == original)
        let next = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(60)).book
        let position = next.capital.noncash[0]
        #expect(
            position.valuations.map(\.value) == [try Money("1000", currency: .eur), try Money("900", currency: .eur)])
        #expect(position.valuation(asOf: fixture.day)?.value == (try Money("900", currency: .eur)))
        #expect(position.valuation(asOf: fixture.day)?.date == original.date)
        #expect(position.replaced(original))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(next), spaceID: fixture.space) == next)
    }

    @Test func aCorrectionOfAnotherDateTheSameValueOrAReplacedValuationIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let book = try flat(fixture)
        #expect(throws: DomainValidationError.self) {
            try correct(fixture, book, value: "900", date: try fixture.day.adding(days: -1))
        }
        #expect(throws: DomainValidationError.self) { try correct(fixture, book, value: "1000") }
        #expect(throws: DomainValidationError.self) { try correct(fixture, book, value: "900", after: 0) }
        let original = book.capital.noncash[0].valuations[0]
        let first = try correct(fixture, book, value: "900")
        let next = try book.applying(first.command, at: fixture.instant.addingTimeInterval(60)).book
        // The first value is no longer current, so a second correction must name the current record.
        #expect(throws: DomainValidationError.self) {
            try correct(fixture, next, value: "950", valuation: original, after: 120)
        }
        let current = try #require(next.capital.noncash[0].valuation(asOf: fixture.day))
        let second = try correct(fixture, next, value: "950", valuation: current, after: 120)
        #expect(second.corrected == current)
    }
}
