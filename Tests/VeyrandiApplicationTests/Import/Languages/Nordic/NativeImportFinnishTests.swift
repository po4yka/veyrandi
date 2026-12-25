import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportFinnishTests {
    @Test func finnishHeadingsMapToColumns() {
        let cooperative = NativeImportSettings.guessColumns([
            "Kirjauspäivä", "Arvopäivä", "Määrä EUROA", "Laji", "Selitys", "Saaja/Maksaja", "Viite", "Viesti",
        ])
        #expect(cooperative[.date] == "Kirjauspäivä")
        #expect(cooperative[.amount] == "Määrä EUROA")
        #expect(cooperative[.payee] == "Saaja/Maksaja")
        #expect(cooperative[.note] == "Selitys")
        let nordea = NativeImportSettings.guessColumns([
            "Kirjauspäivä", "Määrä", "Maksaja", "Maksunsaaja", "Nimi", "Otsikko", "Viitenumero", "Saldo", "Valuutta",
        ])
        #expect(nordea[.amount] == "Määrä")
        #expect(nordea[.currency] == "Valuutta")
        #expect(nordea[.note] == "Otsikko")
    }

    @Test func finnishAccountTypesAndRepeatWords() {
        #expect(NativeImportAccountTypes.type("Säästötili") == .savings)
        #expect(NativeImportAccountTypes.type("Käyttötili") == .bank)
        #expect(NativeImportRepeat(word: "kuukausittain") == .monthly)
    }
}
