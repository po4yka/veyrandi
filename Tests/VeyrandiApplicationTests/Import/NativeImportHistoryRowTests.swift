import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Agent history rows in the import")
struct NativeImportHistoryRowTests {
    private struct Line {
        var source = "Card 2026"
        var kind = LedgerEventImport.SourceKind.statement
        var reference: String
        var date = "2026-09-20"
        var amount = "-12.50"
        var account = "Source"
        var transfer = ""
        var payee = "Bakery"
    }

    private let fixture: NativeEntryFixture
    private let book: LedgerBook
    private let settings = NativeImportSettings(
        columns: [
            .date: "Date", .amount: "Amount", .currency: "Currency", .account: "Account", .transfer: "Transfer",
            .payee: "Payee",
        ])

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func file(_ lines: [Line], id: UUID = UUID()) throws -> NativeImportFile {
        let ids = lines.map { "\($0.source) \($0.reference)" }
        let sheet = try NativeBankFileSheet(
            name: "Agent", headers: ["Date", "Amount", "Currency", "Account", "Transfer", "Payee"],
            rows: lines.map { [$0.date, $0.amount, "EUR", $0.account, $0.transfer, $0.payee] }, rowIDs: ids)
        var sources: [String: NativeImportSourceLine] = [:]
        for (row, line) in zip(ids, lines) {
            let imported = try LedgerEventImport(
                id: id, sourceKind: line.kind, sourceLabel: line.source,
                quote: "\(line.payee) \(line.amount) \(line.reference)",
                inferred: [.category])
            sources[row] = try NativeImportSourceLine(
                origin: LedgerEventOrigin(agent: "Laptop agent", imported: imported), reference: line.reference)
        }
        return NativeImportFile(
            name: "History", digest: id.uuidString, table: try .init(format: .delimited, sheets: [sheet]),
            lines: sources)
    }

    private func preview(
        _ file: NativeImportFile, in book: LedgerBook, settings: NativeImportSettings? = nil
    ) -> NativeImportPreview {
        NativeImportEvaluation.evaluate(file, settings: settings ?? self.settings, book: book)
    }

    private func commit(_ file: NativeImportFile, to book: LedgerBook) throws -> (LedgerBook, LedgerCommand) {
        let command = try NativeImportCommand.prepare(
            preview(file, in: book), file: file, read: fixture.read(book), deviceID: fixture.device,
            instant: fixture.instant)
        return (try book.applying(command, at: fixture.instant).book, command)
    }

    private func balances(_ book: LedgerBook) throws -> [Money?] {
        try [fixture.sourceUnit, fixture.destinationUnit].map { unit in
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            guard case .anchored(let money) = try book.balance(for: reference, asOf: fixture.day).basis else {
                return nil
            }
            return money
        }
    }

    private func event(of row: String, in file: NativeImportFile, book: LedgerBook) throws -> LedgerEvent {
        let origin = try #require(file.lines[row]?.origin)
        return try #require(book.events.first { $0.origin == origin })
    }

    @Test("A history expense keeps its origin and changes no balance")
    func expenseCarriesTheOrigin() throws {
        let file = try file([Line(reference: "s1")])
        #expect(preview(file, in: book).rows.map(\.state) == [.ready])
        let (after, _) = try commit(file, to: book)
        let event = try event(of: "Card 2026 s1", in: file, book: after)
        #expect(event.origin == file.lines["Card 2026 s1"]?.origin)
        #expect(event.origin?.imported?.inferred == [.category])
        #expect(event.components.map(\.purpose) == [.expense])
        #expect(event.content.annotations.excludedFromReports == false)
        #expect(try balances(after) == balances(book))
    }

    @Test("A row on or after the opening of its account is not history")
    func boundary() throws {
        let file = try file([
            Line(reference: "s1", date: "2026-09-23"), Line(reference: "s2", date: "2026-09-24"),
            Line(reference: "s3", date: "2026-10-02"),
            Line(reference: "s4", date: "2026-09-23", account: "Destination", transfer: "Source"),
            Line(reference: "s5", date: "2026-09-24", account: "Destination", transfer: "Source"),
        ])
        #expect(
            preview(file, in: book).rows.map(\.state) == [
                .ready, .failed([.opening]), .failed([.opening]), .ready, .failed([.opening]),
            ])
    }

    @Test("A file import has no history boundary")
    func fileImportHasNoBoundary() throws {
        let file = try NativeImportFile.open(
            Data("Date,Amount,Payee\n2026-09-25,-12.50,Bakery\n".utf8), fileName: "Bank.csv")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        #expect(NativeImportEvaluation.evaluate(file, settings: settings, book: book).rows.map(\.state) == [.ready])
    }

    @Test("A transfer between two accounts of the book moves both and keeps each balance")
    func transferInTheBook() throws {
        let file = try file([Line(reference: "s1", amount: "-40", transfer: "Destination", payee: "")])
        let row = try #require(preview(file, in: book).rows.first)
        #expect(row.state == .ready)
        #expect(row.transfer == .account(.existing(fixture.destinationUnit)))
        let (after, _) = try commit(file, to: book)
        let event = try event(of: "Card 2026 s1", in: file, book: after)
        #expect(event.components.map(\.purpose) == [.transferPrincipal])
        #expect(event.content.classifications.isEmpty)
        let moves = Dictionary(uniqueKeysWithValues: event.content.movements.map { ($0.accountUnit.id, $0.amount) })
        #expect(moves[fixture.sourceUnit.id] == (try Money("-40", currency: .eur)))
        #expect(moves[fixture.destinationUnit.id] == (try Money("40", currency: .eur)))
        #expect(event.content.annotations.excludedFromReports == false)
        #expect(try balances(after) == balances(book))
    }

    @Test("A transfer to an account outside the book is a payment out of reports")
    func oneSidedTransfer() throws {
        let file = try file([
            Line(reference: "s1", amount: "-40", transfer: "Broker abroad", payee: ""),
            Line(reference: "s2", amount: "25", transfer: "Broker abroad", payee: ""),
        ])
        #expect(preview(file, in: book).rows.map(\.transfer) == [.outside, .outside])
        let (after, _) = try commit(file, to: book)
        let out = try event(of: "Card 2026 s1", in: file, book: after)
        #expect(out.components.map(\.purpose) == [.expense])
        #expect(out.content.movements.map(\.amount) == [try Money("-40", currency: .eur)])
        #expect(out.content.annotations.excludedFromReports)
        let back = try event(of: "Card 2026 s2", in: file, book: after)
        #expect(back.components.map(\.purpose) == [.income])
        #expect(back.content.annotations.excludedFromReports)
    }

    @Test("A transfer to its own account fails with the transfer issue")
    func transferToItself() throws {
        let file = try file([Line(reference: "s1", transfer: "source")])
        #expect(preview(file, in: book).rows.map(\.state) == [.failed([.transfer])])
    }

    @Test("A statement row is staged before a message row of the same purchase")
    func statementBeforeMessage() throws {
        let file = try file([
            Line(source: "Bank SMS", kind: .message, reference: "m1", payee: "BAKERY 4411"),
            Line(reference: "s1"), Line(reference: "s2", payee: "Bakery again"),
            Line(source: "Bank SMS", kind: .message, reference: "m2", account: "Destination"),
        ])
        let rows = preview(file, in: book).rows
        #expect(rows.map(\.id) == ["Bank SMS m1", "Card 2026 s1", "Card 2026 s2", "Bank SMS m2"])
        guard case .possibleDuplicate(let match) = rows[0].state else {
            Issue.record("Expected a possible duplicate, got \(rows[0].state)")
            return
        }
        #expect(match.name == "Card 2026 s1")
        #expect(rows[1...].map(\.state) == [.ready, .ready, .ready])
        let (after, _) = try commit(file, to: book)
        #expect(after.events.count == book.events.count + 3)
        #expect(!after.events.contains { $0.origin == file.lines["Bank SMS m1"]?.origin })
        #expect(try event(of: "Card 2026 s1", in: file, book: after).content.movements.count == 1)
    }

    @Test("A source line is added one time, and a removed import frees it")
    func sameLineAcrossImports() throws {
        let first = try file([Line(reference: "s1")])
        let (added, command) = try commit(first, to: book)
        let again = try file([Line(reference: "s1"), Line(reference: "s9")])
        let rows = preview(again, in: added).rows
        #expect(rows.first?.state == .duplicate)
        guard case .possibleDuplicate(let match)? = rows.last?.state else {
            Issue.record("Expected a match with the added record, got \(String(describing: rows.last?.state))")
            return
        }
        #expect(match.name == "Bakery")
        let undo = try NativeImportCommand.undo(
            command, book: added, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let removed = try added.applying(undo, at: fixture.instant).book
        #expect(preview(again, in: removed).rows.map(\.state) == [.ready, .ready])
        let (restored, _) = try commit(again, to: removed)
        #expect(restored.events.filter(\.metadata.state.hasFinancialEffect).count == book.events.count + 2)
    }

    @Test("The same import after its removal ends its evaluation and holds its rows as added")
    func sameImportAfterRemoval() throws {
        let file = try file([Line(reference: "s1"), Line(reference: "s2", amount: "-3")])
        let (added, command) = try commit(file, to: book)
        let undo = try NativeImportCommand.undo(
            command, book: added, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let removed = try added.applying(undo, at: fixture.instant).book
        #expect(preview(file, in: removed).rows.map(\.state) == [.duplicate, .duplicate])
    }

    @Test("A transfer in the statements of both accounts is one transfer")
    func transferInTwoSources() throws {
        let file = try file([
            Line(reference: "s1", amount: "-40", transfer: "Destination", payee: ""),
            Line(
                source: "Cash book", reference: "c1", amount: "40", account: "Destination", transfer: "Source",
                payee: ""),
        ])
        let rows = preview(file, in: book).rows
        #expect(rows.first?.state == .ready)
        guard case .possibleDuplicate(let match)? = rows.last?.state else {
            Issue.record("Expected a possible duplicate, got \(String(describing: rows.last?.state))")
            return
        }
        #expect(match.name == "Card 2026 s1")
    }

    @Test("A one-sided transfer of a later import matches the payment that an earlier import added")
    func oneSidedTransferMatchesTheBook() throws {
        let (added, _) = try commit(
            try file([Line(reference: "s1", amount: "-40", transfer: "Broker abroad", payee: "")]), to: book)
        let message = try file([
            Line(
                source: "Bank SMS", kind: .message, reference: "m1", amount: "-40", transfer: "Broker abroad",
                payee: "")
        ])
        guard case .possibleDuplicate? = preview(message, in: added).rows.first?.state else {
            Issue.record("Expected a possible duplicate")
            return
        }
    }

    @Test("A transfer to a planned account moves into it, and a skipped plan makes it one-sided")
    func transferToAPlannedAccount() throws {
        let file = try file([
            Line(source: "Old card 2024", reference: "o1", date: "2024-03-01", amount: "-5", account: "Old card"),
            Line(reference: "s1", date: "2024-03-02", amount: "-40", transfer: "Old card", payee: ""),
        ])
        let rows = preview(file, in: book).rows
        #expect(rows.map(\.state) == [.ready, .ready])
        #expect(rows.last?.transfer == .account(.planned("old card")))
        let (after, _) = try commit(file, to: book)
        let card = try #require(after.accounts.first { $0.name == "Old card" })
        let unit = try #require(after.units.first { $0.account.id == card.id })
        let event = try event(of: "Card 2026 s1", in: file, book: after)
        let forty = try Money("40", currency: .eur)
        #expect(event.content.movements.contains { $0.accountUnit.id == unit.id && $0.amount == forty })

        var skipped = settings
        skipped.accountEdits["old card"] = .init(name: "Old card", type: .credit, choice: .skip)
        #expect(preview(file, in: book, settings: skipped).rows.map(\.transfer) == [nil, .outside])
    }
}
