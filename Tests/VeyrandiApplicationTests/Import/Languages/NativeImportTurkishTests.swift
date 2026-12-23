import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportTurkishTests {
    @Test func turkishHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns(
            ["İŞLEM TARİHİ", "Tutar", "Para Birimi", "Hesap", "Kategori", "Alıcı", "AÇIKLAMA"])
        #expect(columns[.date] == "İŞLEM TARİHİ")
        #expect(columns[.amount] == "Tutar")
        #expect(columns[.currency] == "Para Birimi")
        #expect(columns[.account] == "Hesap")
        #expect(columns[.category] == "Kategori")
        #expect(columns[.payee] == "Alıcı")
        #expect(columns[.note] == "AÇIKLAMA")
    }

    @Test func dottedAndDotlessLettersGiveOneKeyAndOneSearchMatch() {
        #expect(NativeImportValues.key("İÇECEK") == NativeImportValues.key("içecek"))
        #expect("İnternet".containsInSearch("internet"))
        #expect("IŞIK".caseKey == "ışık".caseKey)
    }
}
