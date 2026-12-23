import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportPolishTests {
    @Test func polishHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns(
            ["#Data operacji", "#Opis operacji", "Kwota", "Waluta", "Rachunek", "Kategoria", "Odbiorca", "Saldo"])
        #expect(columns[.date] == "#Data operacji")
        #expect(columns[.note] == "#Opis operacji")
        #expect(columns[.amount] == "Kwota")
        #expect(columns[.currency] == "Waluta")
        #expect(columns[.account] == "Rachunek")
        #expect(columns[.category] == "Kategoria")
        #expect(columns[.payee] == "Odbiorca")
        #expect(NativeImportSettings.guessColumns(["Data", "Obciążenia", "Uznania"])[.amount] == "Obciążenia")
    }

    @Test func polishAmountsAndDates() throws {
        #expect(try NativeImportValues.amount("-1 234,56 zł", decimalSeparator: ",") == ExactDecimal("-1234.56"))
        #expect(try NativeImportValues.amount("12,50 PLN", decimalSeparator: ",") == ExactDecimal("12.50"))
        #expect(
            NativeImportValues.date("03-05-2026", format: "dd-MM-yyyy")
                == (try FinancialDate(year: 2026, month: 5, day: 3)))
    }

    @Test func polishCellsWithACurrencyKeepTheDecimalCommaAndTheCurrency() throws {
        #expect(NativeImportValues.decimalSeparator(for: ["-12,50 zł", "-1 234,56 zł"]) == ",")
        #expect(!NativeImportValues.marksFit("12,50 pln", currency: try Currency(code: "EUR")))
    }

    @Test func polishWordsNameRepeatsAndAccountTypes() {
        #expect(NativeImportRepeat(word: "co miesiąc") == .monthly)
        #expect(NativeImportAccountTypes.type("Konto oszczędnościowe") == .savings)
    }

    @Test(arguments: [NativeTextEncoding.windows1250, .iso88592])
    func polishTextEncodingsAreSuggestedFirst(encoding: NativeTextEncoding) throws {
        let text = "Data operacji;Opis;Kwota\n2026-05-03;Opłata za mięso i masło, gęś;-12,50\n"
        let data = try #require(text.data(using: encoding == .iso88592 ? .isoLatin2 : .windowsCP1250))
        let first = try #require(NativeTextEncoding.choices(for: data).first)
        #expect(first == encoding)
        #expect(String(data: data, encoding: encoding == .iso88592 ? .isoLatin2 : .windowsCP1250) == text)
    }
}
