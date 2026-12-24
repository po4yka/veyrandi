import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportNorwegianTests {
    @Test func norwegianHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns([
            "Bokføringsdato", "Forklaring", "Rentedato", "Mottaker", "Beløp", "Valuta", "Kontonummer",
        ])
        #expect(columns[.date] == "Bokføringsdato")
        #expect(columns[.note] == "Forklaring")
        #expect(columns[.payee] == "Mottaker")
        #expect(columns[.amount] == "Beløp")
        #expect(columns[.currency] == "Valuta")
        #expect(columns[.account] == "Kontonummer")
    }

    @Test func shortNorwegianHeadingsDoNotMatchInsideOtherWords() {
        let columns = NativeImportSettings.guessColumns(["Date", "Institution", "Amount (USD)"])
        #expect(columns[.amount] == "Amount (USD)")
    }

    @Test func theOutAndInColumnsSignTheAmount() throws {
        let file = """
            "Dato";"Forklaring";"Rentedato";"Ut av konto";"Inn på konto"
            "03.09.2026";"Butikk";"03.09.2026";"12,50";""
            "04.09.2026";"Lønn";"04.09.2026";"";"2 500,00"
            """
        let table = try NativeDelimitedReader.read(Data(file.utf8), name: "bank.csv")
        let sheet = try #require(table.sheets.first)
        #expect(sheet.column("Ut av konto / Inn på konto") == ["-12,50", "2 500,00"])
    }

    @Test(arguments: [
        ("kr 12,50", "12.50"), ("12,50 kr", "12.50"), ("-kr 1 234,00", "-1234"), ("NOK 12,-", "12"),
        ("12,- kroner", "12"), ("−12,50", "-12.50"),
    ])
    func norwegianAmountsParse(text: String, amount: String) throws {
        #expect(try NativeImportValues.amount(text, decimalSeparator: ",") == (try ExactDecimal(amount)))
    }

    @Test func norwegianAccountTypesAndRepeatWords() {
        #expect(NativeImportAccountTypes.type("Sparekonto") == .savings)
        #expect(NativeImportAccountTypes.type("Brukskonto") == .bank)
        #expect(NativeImportRepeat(word: "månedlig") == .monthly)
    }
}
