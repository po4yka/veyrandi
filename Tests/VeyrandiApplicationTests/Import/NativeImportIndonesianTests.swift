import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportIndonesianTests {
    @Test func indonesianHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns(
            ["Tanggal Transaksi", "Nominal", "Mata Uang", "Rekening", "Kategori", "Penerima", "Keterangan", "Saldo"])
        #expect(columns[.date] == "Tanggal Transaksi")
        #expect(columns[.amount] == "Nominal")
        #expect(columns[.currency] == "Mata Uang")
        #expect(columns[.account] == "Rekening")
        #expect(columns[.category] == "Kategori")
        #expect(columns[.payee] == "Penerima")
        #expect(columns[.note] == "Keterangan")
    }

    @Test func rupiahCellsDirectionMarksAndDates() throws {
        #expect(try NativeImportValues.amount("Rp1.250.000,-", decimalSeparator: ",") == ExactDecimal("1250000"))
        #expect(try NativeImportValues.amount("50,000.00 DB", decimalSeparator: ".") == ExactDecimal("-50000"))
        #expect(try NativeImportValues.amount("50,000.00 CR", decimalSeparator: ".") == ExactDecimal("50000"))
        #expect(NativeImportValues.decimalSeparator(for: ["50.000", "1.250.000"]) == ",")
        for text in ["03-08-2026", "3 Agustus 2026", "03-Agt-2026"] {
            let date = NativeImportValues.date(text, format: "yyyy-MM-dd")
            #expect(date == FinancialDate(checkedYear: 2026, month: 8, day: 3))
        }
    }

    @Test func debitAndCreditColumnsBecomeOneSignedColumn() {
        let (headers, rows) = NativeTableHeaders.signedByDirection(
            [["20.000", "0"], ["", "30.000"]], headers: ["Debet", "Kredit"])
        #expect(headers.last == "Jumlah")
        #expect(rows.map(\.last) == ["-20.000", "30.000"])
        let marked = NativeTableHeaders.signedByDirection(
            [["20.000", "DB"], ["30.000", "CR"]], headers: ["Jumlah", "DB/CR"])
        #expect(marked.1.map(\.first) == ["-20.000", "30.000"])
    }
}
