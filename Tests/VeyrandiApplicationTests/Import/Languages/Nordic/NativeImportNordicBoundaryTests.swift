import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportNordicBoundaryTests {
    @Test func aGermanFileKeepsItsOwnAccountColumn() {
        let columns = NativeImportSettings.guessColumns([
            "Auftragskonto", "Buchungstag", "Valutadatum", "Buchungstext", "Verwendungszweck", "Kontonummer", "BLZ",
            "Betrag",
        ])
        #expect(columns[.account] == "Auftragskonto")
        #expect(NativeImportSettings.guessColumns(["Dato", "Beløb", "Kontonummer"])[.account] == "Kontonummer")
    }

    @Test func shortNordicHeadingsMatchCompleteWordsOnly() {
        #expect(NativeImportSettings.guessColumns(["Date", "Description", "Montant", "Utilisateur"])[.account] == nil)
        #expect(NativeImportSettings.guessColumns(["Mandato", "Data movimento", "Importo"])[.date] == "Data movimento")
        #expect(NativeImportSettings.guessColumns(["Pvm", "Summa", "Tili"])[.account] == "Tili")
        #expect(NativeImportSettings.guessColumns(["Dato", "Tekst", "Ud"])[.amount] == "Ud")
    }

    @Test func everyWithdrawalColumnIsSpending() {
        for heading in ["Uttag", "Ut av konto", "Hævet"] {
            #expect(NativeTableHeaders.spending.contains(NativeTableHeaders.heading(heading)), "\(heading)")
        }
    }
}
