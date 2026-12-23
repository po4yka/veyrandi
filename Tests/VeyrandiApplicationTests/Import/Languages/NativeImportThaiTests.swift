import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeImportThaiTests {
    @Test(arguments: [
        ("01/09/2569", "dd/MM/yyyy"), ("01-09-2569", "dd/MM/yyyy"),
        ("01.09.2569", "dd.MM.yyyy"), ("๐๑/๐๙/๒๕๖๙", "dd/MM/yyyy"), ("1 ก.ย. 2569", "yyyy/MM/dd"),
        ("1 กันยายน พ.ศ. 2569", "yyyy/MM/dd"), ("1 ก.ย. 69", "yyyy/MM/dd"),
    ])
    func buddhistYearsBecomeCommonEra(text: String, format: String) throws {
        #expect(NativeImportValues.date(text, format: format) == (try FinancialDate(year: 2026, month: 9, day: 1)))
    }

    @Test func aShortBuddhistYearIsReadOnlyInAThaiTable() {
        let row = [["01/09/69"]]
        #expect(NativeTableHeaders.normalized(row, headers: ["วันที่"]).1 == [["01/09/2569"]])
        #expect(NativeTableHeaders.normalized(row, headers: ["Date"]).1 == row)
        #expect(
            NativeTableHeaders.normalized([["01/09/69", "กาแฟ"]], headers: ["Date", "Note"]).1[0][0] == "01/09/2569")
    }

    @Test func aLeapDayOfABuddhistYearIsRead() throws {
        #expect(
            NativeImportValues.date("29/02/2567", format: "dd/MM/yyyy")
                == (try FinancialDate(year: 2024, month: 2, day: 29)))
    }

    @Test func bahtAmountsFitOnlyBaht() throws {
        #expect(try NativeImportValues.amount("-1,250.50 บาท", decimalSeparator: ".") == ExactDecimal("-1250.5"))
        #expect(try NativeImportValues.amount("฿๕๐", decimalSeparator: ".") == ExactDecimal("50"))
        #expect(NativeImportValues.marksFit("50 บาท", currency: try #require(Currency(isoCode: "THB"))))
        #expect(!NativeImportValues.marksFit("฿50", currency: try #require(Currency(isoCode: "USD"))))
    }

    @Test func aThaiBankFileInWindows874IsReadWithItsColumns() throws {
        let text = "วันที่,รายการ,ถอนเงิน,หมวดหมู่\n13/09/2569,กาแฟ,50.00,อาหาร\n"
        let data = try #require(text.data(using: NativeTextEncoding.windows874.encoding))
        #expect(NativeTextEncoding.choices(for: data).first == .windows874)
        let file = try NativeImportFile.open(data, fileName: "a.csv")
        let settings = NativeImportSettings.suggested(for: file)
        #expect(settings.columns[.date] == "วันที่")
        #expect(settings.columns[.amount] == "ถอนเงิน")
        #expect(settings.columns[.category] == "หมวดหมู่")
        #expect(settings.columns[.note] == "รายการ")
        #expect(settings.expenseSign == .positive)
        #expect(
            NativeImportValues.date("13/09/2569", format: settings.dateFormat)
                == (try FinancialDate(year: 2026, month: 9, day: 13)))
        #expect(settings.ambiguousDateFormats.isEmpty)
    }
}
