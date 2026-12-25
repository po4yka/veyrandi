import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportSwedishTests {
    @Test func bankHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns(
            ["Bokföringsdag", "Kontonummer", "Text", "Belopp", "Saldo", "Valuta"])
        #expect(columns[.date] == "Bokföringsdag")
        #expect(columns[.account] == "Kontonummer")
        #expect(columns[.note] == "Text")
        #expect(columns[.amount] == "Belopp")
        #expect(columns[.currency] == "Valuta")
    }

    @Test func withdrawalAndDepositColumnsBecomeOneSignedAmount() throws {
        let file = """
            "Datum";"Text";"Insättning";"Uttag";"Saldo"
            "2026-09-03";"Bageriet";"";"12,50";"100,00"
            "2026-09-04";"Lön";"2 500,00";"";"2 600,00"
            """
        let table = try NativeDelimitedReader.read(Data(file.utf8), name: "bank.csv")
        let sheet = try #require(table.sheets.first)
        #expect(sheet.column("Uttag / Insättning") == ["-12,50", "2 500,00"])
    }

    @Test func amountsWithKronorMarksAreRead() throws {
        #expect(try NativeImportValues.amount("-1 234,50 kr", decimalSeparator: ",") == ExactDecimal("-1234.50"))
        #expect(try NativeImportValues.amount("99,00 SEK", decimalSeparator: ",") == ExactDecimal("99"))
    }

    @Test func theSekMarkFitsOnlySwedishKronor() throws {
        #expect(!NativeImportValues.marksFit("99,00 SEK", currency: try Currency(code: "EUR")))
        #expect(!NativeImportValues.marksFit("99,00 SEK", currency: try Currency(code: "NOK")))
        #expect(NativeImportValues.marksFit("99,00 kr", currency: try Currency(code: "NOK")))
    }

    @Test func accountTypesAndRepeatWords() {
        #expect(NativeImportAccountTypes.type("Sparkonto") == .savings)
        #expect(NativeImportAccountTypes.type("Lönekonto") == .bank)
        #expect(NativeImportRepeat(word: "månadsvis") == .monthly)
    }
}
