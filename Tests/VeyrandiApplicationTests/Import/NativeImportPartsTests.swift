import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("History import in parts and its removal")
struct NativeImportPartsTests {
    private let fixture: NativeEntryFixture
    private let book: LedgerBook
    private let id = UUID()

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    @Test func theContinueActionAfterAStopAddsEachRowOneTime() throws {
        let command = try prepared(4_000)
        let parts = try NativeImportCommand.parts(command)
        #expect(parts.map(\.events.count) == Array(repeating: 500, count: 8))
        #expect(try NativeImportCommand.parts(command) == parts)
        let dates = parts.flatMap(\.events).map(\.dates.financialDate)
        #expect(dates == dates.sorted())
        var stopped = book
        for part in parts.prefix(3) { stopped = try stopped.applying(part, at: fixture.instant).book }
        #expect(imported(stopped).count == 1_500)
        var continued = stopped
        for part in parts { continued = try continued.applying(part, at: fixture.instant).book }
        let rows = imported(continued)
        #expect(rows.count == 4_000)
        #expect(Set(rows.map(\.id)).count == 4_000)
    }

    @Test func removalTrashesTheRecordsOfTheImportAsOneGroupThatRestores() throws {
        var added = book
        for part in try NativeImportCommand.parts(try prepared(2_000)) {
            added = try added.applying(part, at: fixture.instant).book
        }
        let removal = try #require(
            try NativeImportCommand.remove(
                importID: id, book: added, deviceID: fixture.device, operationID: UUID(), at: fixture.instant))
        let removed = try added.applying(removal, at: fixture.instant).book
        #expect(
            try NativeImportCommand.remove(
                importID: id, book: removed, deviceID: fixture.device, operationID: UUID(), at: fixture.instant) == nil)
        #expect(imported(removed).isEmpty)
        #expect(removed.trash.count == 1)
        #expect(removed.trash.first?.priorEvents.count == 2_000)
        #expect(removed.accounts == added.accounts)
        #expect(removed.catalog.categories == added.catalog.categories)
        let group = try #require(removed.trash.first).group
        let restore = try NativeRecordActions.restore(
            .init(spaceID: removed.spaceID, id: group.id), book: removed, deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant)
        let restored = try removed.applying(restore, at: fixture.instant).book
        #expect(imported(restored).count == 2_000)
        #expect(imported(restored).allSatisfy { $0.origin?.imported?.sourceLabel == "Card 2026" })
    }

    private func imported(_ book: LedgerBook) -> [LedgerEvent] {
        book.events.filter { $0.origin?.imported?.id == id && $0.metadata.state.hasFinancialEffect }
    }

    private func prepared(_ count: Int) throws -> LedgerCommand {
        let rows = (0..<count).map { index in
            (reference: "r\(index)", date: String(format: "2026-09-%02d", 20 - index % 20), amount: "-\(index + 1).00")
        }
        let ids = rows.map { "Card 2026 \($0.reference)" }
        let sheet = try NativeBankFileSheet(
            name: "Agent", headers: ["Date", "Amount", "Currency", "Account", "Payee"],
            rows: rows.map { [$0.date, $0.amount, "EUR", "Source", "Bakery"] }, rowIDs: ids)
        var lines: [String: NativeImportSourceLine] = [:]
        for (key, row) in zip(ids, rows) {
            let origin = try LedgerEventImport(
                id: id, sourceKind: .statement, sourceLabel: "Card 2026", quote: nil, inferred: [])
            lines[key] = try NativeImportSourceLine(
                origin: LedgerEventOrigin(agent: "Laptop agent", imported: origin), reference: row.reference)
        }
        let file = NativeImportFile(
            name: "History", digest: id.uuidString, table: try .init(format: .delimited, sheets: [sheet]),
            lines: lines)
        let settings = NativeImportSettings(
            columns: [.date: "Date", .amount: "Amount", .currency: "Currency", .account: "Account", .payee: "Payee"])
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(preview.readyRows.count == count)
        return try NativeImportCommand.prepare(
            preview, file: file, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
    }
}

extension LedgerCommand {
    fileprivate var events: [LedgerEvent] {
        operations.compactMap { if case .event(let event) = $0 { event } else { nil } }
    }
}
