import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportDanishTests {
    @Test func danishHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns([
            "Bogføringsdato", "Beløb", "Navn", "Beskrivelse", "Valuta", "Hovedkategori", "Underkategori", "Kontonavn",
        ])
        #expect(columns[.date] == "Bogføringsdato")
        #expect(columns[.amount] == "Beløb")
        #expect(columns[.payee] == "Navn")
        #expect(columns[.note] == "Beskrivelse")
        #expect(columns[.currency] == "Valuta")
        #expect(columns[.group] == "Hovedkategori")
        #expect(columns[.category] == "Underkategori")
        #expect(columns[.account] == "Kontonavn")
        let short = NativeImportSettings.guessColumns(["Dato", "Tekst", "Beløb", "Saldo"])
        #expect(short[.date] == "Dato")
        #expect(short[.note] == "Tekst")
        #expect(short[.amount] == "Beløb")
    }

    @Test func theWithdrawnAndDepositedColumnsBecomeOneSignedAmount() throws {
        let file = """
            "Dato";"Tekst";"Hævet";"Indsat"
            "24/11-2026";"Bager";"12,50 kr.";""
            "25/11-2026";"Arbejde";"";"2.500,00 kr."
            """
        let table = try NativeDelimitedReader.read(Data(file.utf8), name: "bank.csv")
        let sheet = try #require(table.sheets.first)
        #expect(sheet.column("Hævet / Indsat") == ["-12,50 kr.", "2.500,00 kr."])
        #expect(!NativeImportValues.dateFormats(for: sheet.column("Dato")).isEmpty)
    }

    @Test func danishAmountsAndDatesAreRead() throws {
        #expect(try NativeImportValues.amount("-1.234,50 kr.", decimalSeparator: ",") == ExactDecimal("-1234.50"))
        #expect(try NativeImportValues.amount("DKK 12,-", decimalSeparator: ",") == ExactDecimal("12"))
        #expect(
            NativeImportValues.date("24/12-2026", format: "yyyy-MM-dd")
                == FinancialDate(checkedYear: 2026, month: 12, day: 24))
        #expect(NativeImportValues.marksFit("12 kr.", currency: try Currency(code: "DKK")))
        #expect(!NativeImportValues.marksFit("12 kr.", currency: try Currency(code: "EUR")))
    }

    @Test func danishAccountTypesAndRepeatWords() {
        #expect(NativeImportAccountTypes.type("Opsparingskonto") == .savings)
        #expect(NativeImportAccountTypes.type("Lønkonto") == .bank)
        #expect(NativeImportRepeat(word: "månedligt") == .monthly)
    }
}
