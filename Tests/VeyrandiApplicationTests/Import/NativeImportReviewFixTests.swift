import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The import defects found in the session review.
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
        // One account block: the category list made no account, so there are no account columns.
        #expect(sheet.rows == [["2026-10-05", "-4.50", "Cafe", "", ""]])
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
