import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// Net worth stops counting an archived noncash position from its archive date. Its valuations and history stay.
struct NativeNoncashArchiveTests {
    private func flat(_ fixture: NativeLedgerFixture) throws -> LedgerBook {
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeNoncashInput(spaceID: fixture.space, cutoff: fixture.day, direction: .asset)
        input.name = "Flat"; input.valuationSource = "Agent estimate"; input.date = try fixture.day.adding(days: -10)
        let prepared = try NativeNoncashPreparation.prepare(
            input, value: Money("1000", currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        return try book.applying(prepared.command, at: fixture.instant).book
    }

    private func archive(
        _ fixture: NativeLedgerFixture, _ book: LedgerBook, on date: FinancialDate, after seconds: TimeInterval = 60
    ) throws -> NativeNoncashArchivePrepared {
        try NativeNoncashArchivePreparation.prepare(
            position: book.capital.noncash[0].id, on: date, cutoff: fixture.day, read: fixture.read(book),
            deviceID: fixture.device, operationID: UUID(), at: fixture.instant.addingTimeInterval(seconds))
    }

    private func counted(_ fixture: NativeLedgerFixture, _ book: LedgerBook) throws -> Bool {
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(book),
            query: .init(
                period: .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30)),
                today: fixture.day, firstWeekday: 2, reportingCurrency: .eur, rates: [],
                valuationInstant: fixture.instant.addingTimeInterval(120),
                timeZone: TimeZone(identifier: "UTC") ?? .gmt)
        ).capital
        return capital.assets.contains { $0.noncashID == book.capital.noncash[0].id }
    }

    @Test func anArchivedPositionStopsCountingFromItsArchiveDateAndKeepsItsHistory() throws {
        let fixture = try NativeLedgerFixture()
        let book = try flat(fixture)
        #expect(try counted(fixture, book))
        let day = try fixture.day.adding(days: -3)
        let prepared = try archive(fixture, book, on: day)
        let archived = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(60)).book
        let position = archived.capital.noncash[0]
        #expect(position.archivedOn == day)
        #expect(position.metadata.state == .archived)
        #expect(position.valuations == book.capital.noncash[0].valuations)
        // The day before the archive still counts the last value; the archive date and later count nothing.
        let owned = try MoneyCalculations.quantity(Money("1000", currency: .eur))
        #expect(try position.ownedValue(asOf: day.adding(days: -1)) == owned)
        #expect(try position.ownedValue(asOf: day) == nil)
        #expect(try !counted(fixture, archived))
        #expect(try archived.balances(asOf: fixture.day) == book.balances(asOf: fixture.day))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(archived), spaceID: fixture.space) == archived)
        let restored = try LedgerRestore.rebuild(archived, destination: SpaceID()).book
        #expect(restored.capital.noncash[0].archivedOn == day)
        #expect(restored.capital.noncash[0].metadata.state == .archived)
    }

    @Test func anEarlyFutureOrRepeatedArchiveAndALaterValueAreRefused() throws {
        let fixture = try NativeLedgerFixture()
        let book = try flat(fixture)
        #expect(throws: DomainValidationError.self) { try archive(fixture, book, on: fixture.day.adding(days: -11)) }
        #expect(throws: DomainValidationError.self) { try archive(fixture, book, on: fixture.day.adding(days: 1)) }
        let prepared = try archive(fixture, book, on: fixture.day)
        let archived = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(60)).book
        #expect(throws: DomainValidationError.self) {
            try archive(fixture, archived, on: fixture.day, after: 120)
        }
        var input = NativeNoncashInput(
            spaceID: fixture.space, cutoff: fixture.day, direction: .asset, source: archived.capital.noncash[0])
        input.valuationSource = "Late estimate"
        #expect(throws: DomainValidationError.self) {
            try NativeNoncashPreparation.prepare(
                input, value: Money("900", currency: .eur), read: fixture.read(archived), deviceID: fixture.device,
                at: fixture.instant.addingTimeInterval(120))
        }
    }
}
