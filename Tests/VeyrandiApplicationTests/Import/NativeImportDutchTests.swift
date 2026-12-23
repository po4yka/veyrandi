import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportDutchTests {
    @Test func dutchAndBelgianHeadingsMapToColumns() {
        let ing = NativeImportSettings.guessColumns([
            "Datum", "Naam / Omschrijving", "Rekening", "Tegenrekening", "Code", "Af Bij", "Bedrag (EUR)",
            "Mutatiesoort", "Mededelingen",
        ])
        #expect(ing[.date] == "Datum")
        #expect(ing[.payee] == "Naam / Omschrijving")
        #expect(ing[.account] == "Rekening")
        #expect(ing[.amount] == "Bedrag (EUR)")
        #expect(ing[.note] == "Mededelingen")
        let kbc = NativeImportSettings.guessColumns(
            ["Rekeningnummer", "Naam", "Munt", "Datum", "Omschrijving", "Valuta", "Bedrag"])
        #expect(kbc[.account] == "Rekeningnummer")
        #expect(kbc[.currency] == "Munt")
        #expect(kbc[.date] == "Datum")
        #expect(kbc[.payee] == "Naam")
        #expect(kbc[.note] == "Omschrijving")
    }

    @Test func theAfBijColumnSignsTheAmount() throws {
        let file = """
            "Datum";"Naam / Omschrijving";"Af Bij";"Bedrag (EUR)"
            "20260903";"Bakker";"Af";"12,50"
            "20260904";"Werkgever";"Bij";"2.500,00"
            """
        let table = try NativeDelimitedReader.read(Data(file.utf8), name: "ing.csv")
        let sheet = try #require(table.sheets.first)
        #expect(sheet.column("Bedrag (EUR)") == ["-12,50", "2.500,00"])
        #expect(NativeImportValues.dateFormats(for: sheet.column("Datum")) == ["yyyyMMdd"])
    }

    @Test func dutchAccountTypesAndRepeatWords() {
        #expect(NativeImportAccountTypes.type("Spaarrekening") == .savings)
        #expect(NativeImportAccountTypes.type("Betaalrekening") == .bank)
        #expect(NativeImportRepeat(word: "maandelijks") == .monthly)
    }
}
