import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native bank import of Hebrew files")
struct NativeImportHebrewTests {
    @Test func columnAccountAndRepeatWords() {
        let headers = ["תאריך", "\u{200F}תיאור", "סכום בש\"ח", "מטבע", "קטגוריה", "שם בית העסק"]
        #expect(
            NativeImportSettings.guessColumns(headers) == [
                .date: headers[0], .note: headers[1], .amount: headers[2], .currency: headers[3],
                .category: headers[4], .payee: headers[5],
            ])
        #expect(NativeImportAccountTypes.type("כרטיס אשראי") == .credit)
        #expect(NativeImportRepeat(word: "חודשי") == .monthly)
    }

    @Test func debitAndCreditColumnsSignTheAmount() {
        let headers = ["תאריך", "תיאור", "אסמכתא", "חובה", "זכות", "יתרה"]
        let (names, rows) = NativeTableHeaders.normalized(
            [["24/09/2026", "קפה", "1", "12.50", "", "100"], ["24/09/2026", "משכורת", "2", "", "900", "1000"]],
            headers: headers)
        #expect(names.last == "חובה / זכות")
        #expect(rows.map(\.last) == ["-12.50", "900"])
    }

    @Test func amountsWithShekelMarks() throws {
        #expect(try NativeImportValues.amount("-₪1,250.50", decimalSeparator: ".") == ExactDecimal("-1250.50"))
        for text in ["₪1,250.50", "1,250.50 ₪", "1,250.50 ש\"ח", "\u{200F}1,250.50\u{2069}"] {
            #expect(try NativeImportValues.amount(text, decimalSeparator: ".") == ExactDecimal("1250.50"))
        }
    }

    @Test(arguments: [NativeTextEncoding.windows1255, .iso88598])
    func hebrewEncodingsAreDetected(encoding: NativeTextEncoding) throws {
        let text = "תאריך;סכום;תיאור\n24/09/2026;12.50;קפה\n"
        let data = try #require(text.data(using: encoding.encoding))
        #expect(NativeTextEncoding.choices(for: data).first?.text(data) == text)
    }

    @Test func russianWordsAreNotHebrewColumns() throws {
        let text = "Дата;Сумма;Описание\n01.10.2026;500,00;Зачисление\n"
        let data = try #require(text.data(using: NativeTextEncoding.windows1251.encoding))
        #expect(NativeTextEncoding.choices(for: data).first?.text(data) == text)
    }
}
