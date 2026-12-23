import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native bank import of Arabic files")
struct NativeImportArabicTests {
    @Test func columnAccountAndRepeatWords() {
        let headers = ["تاريخ العملية", "الوصف", "المبلغ", "العملة", "الفئة", "المستفيد"]
        #expect(
            NativeImportSettings.guessColumns(headers) == [
                .date: headers[0], .note: headers[1], .amount: headers[2], .currency: headers[3],
                .category: headers[4], .payee: headers[5],
            ])
        #expect(NativeImportAccountTypes.type("بطاقة ائتمان") == .credit)
        #expect(NativeImportRepeat(word: "شهريًا") == .monthly)
    }

    @Test func digitsSeparatorsAndDates() throws {
        #expect(try NativeImportValues.amount("-١٬٢٥٠٫٥٠", decimalSeparator: ".") == ExactDecimal("-1250.50"))
        #expect(try NativeImportValues.amount("١٬٢٥٠٫٥٠", decimalSeparator: ",") == ExactDecimal("1250.50"))
        #expect(
            NativeImportValues.date("\u{200F}٠٣/٠٥/٢٠٢٦", format: "dd/MM/yyyy")
                == (try FinancialDate(year: 2026, month: 5, day: 3)))
    }

    @Test(arguments: [NativeTextEncoding.windows1256, .iso88596])
    func arabicEncodingsAreDetected(encoding: NativeTextEncoding) throws {
        let text = "تاريخ;مبلغ;الوصف\n03/05/2026;12.50;قهوة\n"
        let data = try #require(text.data(using: encoding.encoding))
        #expect(NativeTextEncoding.choices(for: data).first == encoding)
        #expect(encoding.text(data) == text)
    }
}
