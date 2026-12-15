import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportReviewFixTests {
    @Test("QIF amounts: a lone comma is decimal unless it groups thousands; the last separator is decimal")
    func qifAmounts() {
        #expect(NativeQIFReader.amount("1,5") == "1.5")
        #expect(NativeQIFReader.amount("-12,50") == "-12.50")
        #expect(NativeQIFReader.amount("1,234") == "1234")
        #expect(NativeQIFReader.amount("1.234,56") == "1234.56")
        #expect(NativeQIFReader.amount("1,234.56") == "1234.56")
    }

    @Test("A QIF file keeps its last record without a final caret and skips category lists")
    func qifStructure() throws {
        let text = """
            !Type:Cat
            NFood
            DFood and drink
            ^
            !Type:Bank
            D10/5'26
            T-4,50
            PCafe
            """
        let table = try NativeBankFileReader.read(Data(text.utf8), fileName: "History.qif")
        let sheet = try #require(table.sheets.first)
        #expect(sheet.rows == [["2026-10-05", "-4.50", "Cafe", "", "", ""]])
    }

    @Test(arguments: ["T-100.00", "U-100.00", "T60.00", "T-60.00\nU-80", "Tinvalid"])
    func anUnbalancedQIFSplitKeepsEveryPartOutOfTheLedger(_ total: String) throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let text = "!Type:Bank\nD10/07'26\n\(total)\nSFood\n$-25.00\nSOther\n$-35.00\n^\nD10/08'26\nT-2\n^"
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "Split.qif")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(preview.failedCount == 2)
        #expect(preview.rows.prefix(2).allSatisfy { $0.state == .failed([.splitTotal]) })
        #expect(preview.rows.prefix(2).compactMap { $0.amount?.amount.canonicalString } == ["25", "35"])
        #expect(preview.readyRows.compactMap { $0.amount?.amount.canonicalString } == ["2"])
    }

    @Test func aBalancedSplitWithInvalidPrecisionCannotPostItsLastPartAlone() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let text = "!Type:Bank\nD10/07'26\nT-100\nSA\n$-25.001\nSB\n$-34.999\nSC\n$-40.00\n^"
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "Split.qif")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(preview.failedCount == 3)
        #expect(preview.rows.last?.state == .failed([.splitIncomplete]))
        #expect(!preview.canCommit)
    }

    @Test(arguments: [1, 2, 3])
    func mirroredQIFTransfersPairOncePerMovement(_ count: Int) throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let debit = "D10/07'26\nT-40.00\nL[Destination]\n^\n"
        let credit = "D10/07'26\nT40.00\nL[Source]\n^\n"
        let text =
            "!Account\nNDestination\nTCash\n^\n!Type:Cash\n" + String(repeating: credit, count: min(2, count))
            + "!Account\nNSource\nTBank\n^\n!Type:Bank\n" + String(repeating: debit, count: count)
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "Mirror.qif")
        let settings = NativeImportSettings.suggested(for: file)
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(preview.possibleDuplicateCount == min(2, count))
        let command = try NativeImportCommand.prepare(
            preview, file: file, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        let result = try book.applying(command, at: fixture.instant).book
        let moves = result.events.flatMap(\.movements).filter { $0.accountUnit.id == fixture.sourceUnit.id }
        #expect(moves.map { $0.amount.amount.canonicalString } == Array(repeating: "-40", count: count))
        #expect(NativeImportEvaluation.evaluate(file, settings: settings, book: result).readyRows.isEmpty)
    }

    @Test(arguments: ["L[Destination]", "S[Destination]\n$-40.00"])
    func qifTransfer(_ category: String) throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let text = "!Type:Bank\nD10/07'26\nT-40.00\n\(category)\n^\n"
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "Transfer.qif")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        let command = try NativeImportCommand.prepare(
            preview, file: file, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        let result = try book.applying(command, at: fixture.instant).book
        let event = try #require(result.events.first)
        #expect(event.components.map(\.purpose) == [.transferPrincipal])
        #expect(event.movements.map { $0.accountUnit.id } == [fixture.sourceUnit.id, fixture.destinationUnit.id])
        let expected = try [Money("-40", currency: .eur), Money("40", currency: .eur)]
        #expect(event.movements.map(\.amount) == expected)
    }

    @Test("Accounting parentheses with a sign inside are refused, not turned positive")
    func signedParentheses() throws {
        #expect(try NativeImportValues.amount("(5)", decimalSeparator: ".") == ExactDecimal("-5"))
        #expect(throws: DomainValidationError.self) { try NativeImportValues.amount("(-5)", decimalSeparator: ".") }
    }

    @Test("A small workbook number keeps plain digits")
    func smallWorkbookNumber() {
        #expect(NativeWorkbookCell.decimal(0.00001) == "0.00001")
        #expect(NativeWorkbookCell.decimal(12.5) == "12.5")
    }
}
