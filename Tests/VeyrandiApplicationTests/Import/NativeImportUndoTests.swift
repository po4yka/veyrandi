import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Balance lines, possible duplicates, and Undo import on a real book.
@Suite("Native bank import balance, duplicates, and undo")
struct NativeImportUndoTests {
    private struct Context {
        let fixture: NativeEntryFixture
        var book: LedgerBook
        let file: NativeImportFile
        var settings: NativeImportSettings

        var preview: NativeImportPreview { NativeImportEvaluation.evaluate(file, settings: settings, book: book) }

        mutating func commit(at instant: Date) throws -> LedgerCommand {
            let command = try NativeImportCommand.prepare(
                preview, file: file, read: fixture.read(book), deviceID: fixture.device, instant: instant)
            book = try book.applying(command, at: instant).book
            return command
        }

        mutating func undo(_ command: LedgerCommand, at instant: Date) throws {
            let undo = try NativeImportCommand.undo(
                command, book: book, deviceID: fixture.device, operationID: UUID(), at: instant)
            book = try book.applying(undo, at: instant).book
        }
    }

    /// The fixture opens its accounts on `fixture.day`; these rows fall on that day and later.
    private func context(_ text: String? = nil, name: String = "Bank.csv") throws -> Context {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let body = text ?? "Date,Amount,Payee\n2026-09-24,-12.50,Bakery\n2026-09-24,300,Employer\n"
        let file = try NativeImportFile.open(Data(body.utf8), fileName: name)
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        return .init(fixture: fixture, book: book, file: file, settings: settings)
    }

    private func balance(_ unit: AccountUnit, _ context: Context) throws -> Money {
        let reference = ScopedReference<AccountUnit>(spaceID: context.book.spaceID, id: unit.id)
        guard case .anchored(let money) = try context.book.balance(for: reference, asOf: context.fixture.day).basis
        else { throw DomainValidationError.invalidState("no balance") }
        return money
    }

    @Test("The balance line gives the exact value before and after the ready rows")
    func balanceLine() throws {
        let context = try context()
        let unit = context.fixture.sourceUnit
        let before = try balance(unit, context)
        let lines = context.preview.balanceLines(book: context.book, asOf: context.fixture.day)
        #expect(lines.count == 1)
        let line = try #require(lines.first)
        #expect(line.name == context.fixture.source.name)
        #expect(line.before == before)
        #expect(line.after == (try before.adding(Money("287.50", currency: unit.currency))))
    }

    @Test("A row dated after the balance date or before the opening does not move the line")
    func balanceLineUsesTheBalanceRule() throws {
        let context = try context("Date,Amount\n2026-09-25,-5\n2026-09-23,-7\n2026-09-24,-1\n")
        let line = try #require(context.preview.balanceLines(book: context.book, asOf: context.fixture.day).first)
        let before = try #require(line.before)
        #expect(line.after == (try before.adding(Money("-1", currency: before.currency))))
    }

    @Test("A new account starts its line at zero and has no earlier value")
    func balanceLineOfANewAccount() throws {
        var context = try context("Date,Amount,Account,Currency\n2026-10-01,-30,Travel card,EUR\n")
        context.settings.target = nil
        let today = try FinancialDate(year: 2026, month: 12, day: 1)
        let line = try #require(context.preview.balanceLines(book: context.book, asOf: today).first)
        #expect(line.name == "Travel card")
        #expect(line.before == nil)
        #expect(line.after == (try Money("-30", currency: .eur)))
    }

    @Test("A row that matches a record waits for Keep both and is not imported before it")
    func possibleDuplicate() throws {
        var context = try context()
        let first = try NativeImportFile.open(
            Data("Date,Amount,Payee\n2026-09-24,-12.50,bakery\n".utf8), fileName: "Other.csv")
        var settings = NativeImportSettings.suggested(for: first)
        settings.target = context.fixture.sourceUnit.id
        let earlier = try NativeImportCommand.prepare(
            NativeImportEvaluation.evaluate(first, settings: settings, book: context.book), file: first,
            read: context.fixture.read(context.book), deviceID: context.fixture.device,
            instant: context.fixture.instant)
        context.book = try context.book.applying(earlier, at: context.fixture.instant).book

        let row = try #require(context.preview.rows.first)
        guard case .possibleDuplicate(let match) = row.state else {
            Issue.record("Expected a possible duplicate, got \(row.state)")
            return
        }
        #expect(match.date == context.fixture.day)
        #expect(match.amount == (try Money("12.50", currency: context.fixture.sourceUnit.currency)))
        #expect(context.preview.possibleDuplicateCount == 1)
        #expect(context.preview.readyRows.count == 1, "Only Employer is ready")

        context.settings.keptDuplicates.insert(row.id)
        #expect(context.preview.rows.first?.state == .ready)
        #expect(context.preview.readyRows.count == 2)
    }

    @Test("Undo takes a refund of an imported purchase with it")
    func undoTakesLinkedRefund() throws {
        var context = try context("Date,Amount,Payee\n2026-09-24,-30,Bakery\n")
        let before = try balance(context.fixture.sourceUnit, context)
        let command = try context.commit(at: context.fixture.instant)
        let purchase = try #require(context.book.events.first { $0.components.contains { $0.purpose == .expense } })
        let later = context.fixture.instant.addingTimeInterval(1)
        let refund = try NativePurchaseRefund.prepare(
            of: purchase, amount: Money("10", currency: context.fixture.sourceUnit.currency),
            on: purchase.dates.financialDate, read: context.fixture.read(context.book),
            stamp: (context.fixture.device, later))
        context.book = try context.book.applying(refund, at: later).book
        #expect(context.book.linkedRecords(of: purchase.id).count == 1)

        try context.undo(command, at: later.addingTimeInterval(1))
        #expect(context.book.linkedRecords(of: purchase.id).isEmpty)
        #expect(try balance(context.fixture.sourceUnit, context) == before)
        #expect(context.book.trash.first?.priorEvents.count == 2)
    }

    @Test("Undo removes the records from the balance and hides the accounts and categories of the batch")
    func undo() throws {
        var context = try context("Date,Amount,Account,Currency,Category\n2026-10-01,-30,Travel card,EUR,Taxi\n")
        context.settings.target = nil
        let accounts = context.book.accounts.count, categories = context.book.catalog.categories.count
        let command = try context.commit(at: context.fixture.instant)
        #expect(context.book.accounts.count == accounts + 1)
        #expect(context.book.catalog.categories.count == categories + 1)

        try context.undo(command, at: context.fixture.instant)
        let removed = context.book.events.allSatisfy { !$0.metadata.state.hasFinancialEffect }
        #expect(removed)
        #expect(context.book.trash.count == 1)
        #expect(context.book.accounts.filter(\.metadata.state.isActive).count == accounts)
        #expect(context.book.catalog.categories.filter(\.metadata.state.isActive).count == categories)

        let group = try #require(context.book.trash.first).group
        let restore = try NativeRecordActions.restore(
            .init(spaceID: context.book.spaceID, id: group.id), book: context.book, deviceID: context.fixture.device,
            operationID: UUID(), at: context.fixture.instant)
        let restored = try context.book.applying(restore, at: context.fixture.instant).book
        let back = restored.events.allSatisfy { $0.metadata.state.hasFinancialEffect }
        #expect(back, "Trash can bring the records back")
        #expect(restored.accounts.filter(\.metadata.state.isActive).count == accounts + 1, "The account shows again")
        #expect(restored.units.allSatisfy { $0.metadata.state.isActive })
        #expect(restored.catalog.categories.filter(\.metadata.state.isActive).count == categories + 1)
    }

    @Test("Undo keeps an account that a later record uses")
    func undoKeepsAUsedAccount() throws {
        var context = try context("Date,Amount,Account,Currency\n2026-10-01,-30,Travel card,EUR\n")
        context.settings.target = nil
        let command = try context.commit(at: context.fixture.instant)

        let second = try NativeImportFile.open(
            Data("Date,Amount,Account,Currency\n2026-10-02,-5,Travel card,EUR\n".utf8), fileName: "Second.csv")
        let later = try NativeImportCommand.prepare(
            NativeImportEvaluation.evaluate(second, settings: .suggested(for: second), book: context.book),
            file: second, read: context.fixture.read(context.book), deviceID: context.fixture.device,
            instant: context.fixture.instant)
        context.book = try context.book.applying(later, at: context.fixture.instant).book

        try context.undo(command, at: context.fixture.instant)
        #expect(context.book.accounts.contains { $0.name == "Travel card" && $0.metadata.state.isActive })
        #expect(context.book.events.filter(\.metadata.state.hasFinancialEffect).count == 1)
    }

    @Test("After Undo the same file imports again with new identities")
    func importAgainAfterUndo() throws {
        var context = try context()
        let first = try context.commit(at: context.fixture.instant)
        #expect(context.preview.rows.map(\.state) == Array(repeating: .duplicate, count: 2))

        try context.undo(first, at: context.fixture.instant)
        #expect(context.preview.rows.map(\.state) == [.ready, .ready])

        _ = try context.commit(at: context.fixture.instant.addingTimeInterval(60))
        #expect(context.book.events.filter(\.metadata.state.hasFinancialEffect).count == 2)
        #expect(context.preview.rows.map(\.state) == Array(repeating: .duplicate, count: 2))
    }

    @Test("A row that the person moved to Trash alone stays imported")
    func oneTrashedRowStaysImported() throws {
        var context = try context()
        _ = try context.commit(at: context.fixture.instant)
        let event = try #require(context.book.events.first)
        let trash = try NativeRecordActions.trash(
            [.init(spaceID: context.book.spaceID, id: event.id)], book: context.book,
            deviceID: context.fixture.device, operationID: UUID(), at: context.fixture.instant)
        context.book = try context.book.applying(trash, at: context.fixture.instant).book
        #expect(context.preview.rows.map(\.state) == Array(repeating: .duplicate, count: 2))
    }

    @Test("Moving the only imported record to Trash does not allow reimport")
    func singleRecordTrashStaysImported() throws {
        var context = try context("Date,Amount,Payee\n2026-09-24,-12.50,Bakery\n")
        let fixture = context.fixture
        _ = try context.commit(at: fixture.instant)
        let event = try #require(context.book.events.first)
        let trash = try NativeRecordActions.trash(
            [.init(spaceID: fixture.space, id: event.id)], book: context.book, deviceID: fixture.device,
            operationID: UUID(), at: fixture.instant)
        context.book = try context.book.applying(trash, at: fixture.instant).book

        #expect(context.preview.rows.map(\.state) == [.duplicate])
        #expect(!context.preview.canCommit)
    }

    @Test("Restoring an undone import cannot duplicate a reimported row")
    func restoreAfterReimportIsRefused() throws {
        var context = try context("Date,Amount,Payee\n2026-09-24,-12.50,Bakery\n")
        let fixture = context.fixture
        let imported = try context.commit(at: fixture.instant)
        try context.undo(imported, at: fixture.instant.addingTimeInterval(1))
        _ = try context.commit(at: fixture.instant.addingTimeInterval(2))
        let group = try #require(context.book.trash.first?.group)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: group.id), book: context.book, deviceID: fixture.device,
                operationID: UUID(), at: fixture.instant.addingTimeInterval(3))
        }
        #expect(try balance(fixture.sourceUnit, context) == Money("487.50", currency: .eur))
    }

    @Test("Undo fails when the records already left the book")
    func undoOfRemovedRecordsFails() throws {
        var context = try context()
        let command = try context.commit(at: context.fixture.instant)
        try context.undo(command, at: context.fixture.instant)
        #expect(throws: (any Error).self) { try context.undo(command, at: context.fixture.instant) }
    }
}
