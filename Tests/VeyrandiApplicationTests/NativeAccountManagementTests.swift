import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAccountManagementTests {
    private let fixture: NativeEntryFixture
    private let book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private var later: Date { fixture.instant.addingTimeInterval(60) }

    private func overview(_ book: LedgerBook) throws -> NativeOverviewSnapshot {
        let month = try FinancialDateRange(
            start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30))
        let query = try NativeOverviewQuery(
            period: month, today: fixture.day, reportingCurrency: .eur, valuationInstant: later, timeZone: .gmt)
        return try NativeOverviewProjection.calculate(read: fixture.read(book), query: query)
    }

    @Test func anAccountOutOfTotalsLeavesTheAssetTotalAndComesBack() throws {
        #expect(try overview(book).capital.assetTotal == (try Money("600", currency: .eur)))
        let out = try NativeAccountManagement.setInTotals(
            false, account: fixture.destination.id, book: book, deviceID: fixture.device, operationID: UUID(),
            at: later)
        let excluded = try book.applying(out, at: later).book
        #expect(excluded.accounts.first { $0.id == fixture.destination.id }?.inclusion.inTotals == false)
        #expect(try overview(excluded).capital.assetTotal == (try Money("500", currency: .eur)))
        #expect(throws: DomainValidationError.self) {
            try NativeAccountManagement.setInTotals(
                false, account: fixture.destination.id, book: excluded, deviceID: fixture.device,
                operationID: UUID(), at: later)
        }
        let back = try NativeAccountManagement.setInTotals(
            true, account: fixture.destination.id, book: excluded, deviceID: fixture.device, operationID: UUID(),
            at: later)
        #expect(
            try overview(excluded.applying(back, at: later).book).capital.assetTotal
                == (try Money("600", currency: .eur)))
    }

    @Test func archiveKeepsTheRecordsAndRestoreBringsTheAccountBack() throws {
        let archive = try NativeAccountManagement.archive(
            fixture.destination.id, book: book, deviceID: fixture.device, operationID: UUID(), at: later)
        let archived = try book.applying(archive, at: later).book
        #expect(archived.accounts.first { $0.id == fixture.destination.id }?.metadata.state == .archived)
        #expect(archived.units.first { $0.id == fixture.destinationUnit.id }?.metadata.state == .archived)
        #expect(archived.openings.count == book.openings.count)
        #expect(throws: DomainValidationError.self) {
            try NativeAccountManagement.archive(
                fixture.destination.id, book: archived, deviceID: fixture.device, operationID: UUID(), at: later)
        }
        let restore = try NativeAccountManagement.restore(
            fixture.destination.id, book: archived, deviceID: fixture.device, operationID: UUID(), at: later)
        let restored = try archived.applying(restore, at: later).book
        #expect(restored.accounts.first { $0.id == fixture.destination.id }?.metadata.state == .active)
        #expect(restored.units.first { $0.id == fixture.destinationUnit.id }?.metadata.state == .active)
    }

    @Test func anAddedCurrencyUnitStartsAtZeroOnItsDayAndRefusesADuplicate() throws {
        let unitID = EntityID<AccountUnit>()
        let add = try NativeAccountManagement.addUnit(
            .usd, to: fixture.source.id, opened: fixture.day, unitID: unitID, book: book,
            deviceID: fixture.device, operationID: UUID(), at: later)
        let added = try book.applying(add, at: later).book
        let unit = try #require(added.units.first { $0.id == unitID })
        #expect(unit.account.id == fixture.source.id && unit.currency == .usd)
        let balance = try added.balance(for: .init(spaceID: fixture.space, id: unitID), asOf: fixture.day)
        #expect(balance.basis == .anchored(try Money("0", currency: .usd)))
        #expect(throws: DomainValidationError.self) {
            try NativeAccountManagement.addUnit(
                .eur, to: fixture.source.id, opened: fixture.day, unitID: .init(), book: added,
                deviceID: fixture.device, operationID: UUID(), at: later)
        }
    }

    @Test func reconcileStatesTheDifferenceAndRecordsOneAdjustment() throws {
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let check = try NativeAccountManagement.reconcile(
            unit, asOf: fixture.day, statement: Money("480.50", currency: .eur), book: book,
            deviceID: fixture.device, operationID: UUID(), at: later)
        #expect(check.ledger == (try Money("500", currency: .eur)))
        #expect(check.difference == (try Money("-19.50", currency: .eur)))
        let command = check.command
        let adjusted = try book.applying(command, at: later).book
        #expect(
            try adjusted.balance(for: unit, asOf: fixture.day).basis == .anchored(try Money("480.50", currency: .eur)))
        let same = try NativeAccountManagement.reconcile(
            unit, asOf: fixture.day, statement: Money("480.50", currency: .eur), book: adjusted,
            deviceID: fixture.device, operationID: UUID(), at: later)
        let matched = try adjusted.applying(same.command, at: later)
        #expect(same.difference.isZero)
        #expect(matched.book.events == adjusted.events)
        #expect(matched.book.reconciliations.count == 2)
        #expect(matched.book.reconciliations.last?.adjustment == nil)
        #expect(try matched.book.applying(same.command, at: later).replayed)
    }

    @Test func reorderPutsTheAccountsInTheChosenOrder() throws {
        let order = [fixture.destination.id, fixture.source.id]
        let command = try NativeAccountManagement.reorder(
            order, book: book, deviceID: fixture.device, operationID: UUID(), at: later)
        let reordered = try book.applying(command, at: later).book
        #expect(reordered.accounts.map(\.id) == order)
        #expect(throws: DomainValidationError.self) {
            try NativeAccountManagement.reorder(
                [fixture.source.id], book: book, deviceID: fixture.device, operationID: UUID(), at: later)
        }
    }
}
