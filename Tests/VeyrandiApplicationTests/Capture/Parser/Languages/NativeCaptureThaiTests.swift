import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

private func day(_ month: Int = 9, _ day: Int = 24, year: Int = 2026) throws -> FinancialDate {
    try FinancialDate(year: year, month: month, day: day)
}

private func input(
    _ text: String, _ source: NativeCaptureSource = .text, categories: [String] = []
) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: source, text: text, today: day(), localeIdentifier: "th_TH", categoryNames: categories)
}

struct NativeCaptureThaiTests {
    @Test(arguments: [
        ("กาแฟ 50 บาท", "50"), ("กาแฟ50บาท", "50"), ("กาแฟ ฿50", "50"), ("กาแฟ ๕๐ บาท", "50"),
        ("กาแฟ 1,250.50 บ.", "1250.5"), ("ค่าเช่า 5 พันบาท", "5000"), ("รถ 3 หมื่น", "30000"),
        ("บ้าน 1.5 ล้านบาท", "1500000"), ("ที่ดิน 2 แสน 5 หมื่นบาท", "250000"), ("ของ 1 ล้านครึ่ง", "1500000"),
        ("ซื้อกาแฟ 2 แก้ว 90 บาท", "90"), ("ข้าว 60 วันนี้", "60"), ("ตั๋วรถ 450 ร้อยเอ็ด", "450"),
        ("ข้าวซอย 60 ล้านนา", "60"), ("กาแฟ 50 วันศุกร์", "50"), ("ค่าไฟ 1200 เดือนกันยายน", "1200"),
        ("ของขวัญ 500 ปีใหม่", "500"), ("ค่าเช่า 5 พัน 500 บาท", "5500"), ("เค้ก 2 ปอนด์ 650 บาท", "650"),
    ])
    func bahtAmountsAreRead(text: String, amount: String) throws {
        let items = NativeCaptureParser.parse(try input(text)).items
        #expect(items.count == 1)
        #expect(items.first?.amount == (try ExactDecimal(amount)), "\(text)")
        #expect(items.first?.currencyCode != "USD")
    }

    @Test(arguments: [
        ("12 ก.ย. 2569 กาแฟ 50 บาท", 9, 12, 2026), ("12 กันยายน พ.ศ. 2569 กาแฟ 50 บาท", 9, 12, 2026),
        ("12ก.ย.69 กาแฟ 50 บาท", 9, 12, 2026), ("12/09/2569 กาแฟ 50 บาท", 9, 12, 2026),
        ("12/09/69 กาแฟ 50 บาท", 9, 12, 2026), ("2569-09-12 กาแฟ 50 บาท", 9, 12, 2026),
        ("12 ก.ย. กาแฟ 50 บาท", 9, 12, 2026), ("30 ธ.ค. กาแฟ 50 บาท", 12, 30, 2025),
        ("กาแฟ 50 บาท เมื่อวาน", 9, 23, 2026), ("เมื่อวานซืนกาแฟ 50 บาท", 9, 22, 2026),
        ("วันนี้กาแฟ 50 บาท", 9, 24, 2026),
    ])
    func thaiDatesAreRead(text: String, month: Int, dayOfMonth: Int, year: Int) throws {
        let items = NativeCaptureParser.parse(try input(text)).items
        #expect(items.count == 1)
        #expect(items.first?.date == (try day(month, dayOfMonth, year: year)), "\(text)")
        #expect(items.first?.amount == (try ExactDecimal("50")))
        #expect(items.first?.name == "กาแฟ", "\(text)")
    }

    @Test func repeatsIncomeCategoriesAndSeveralEntriesAreRead() throws {
        let rent = try #require(
            NativeCaptureParser.parse(try input("ค่าเช่า 7000 บาท ทุกเดือน", categories: ["เช่า"])).items.first)
        #expect(rent.repeatRule == .monthly)
        #expect(rent.categoryHint == "เช่า")
        let salary = try #require(NativeCaptureParser.parse(try input("เงินเดือน 3 หมื่นบาท")).items.first)
        #expect(salary.kind == .income)
        let two = NativeCaptureParser.parse(try input("กาแฟ 50 บาท และขนม 30 บาท")).items
        #expect(two.map(\.amount) == [try ExactDecimal("50"), try ExactDecimal("30")])
    }

    @Test(arguments: ["จ่ายเงินเดือนแม่บ้าน 9000 บาท", "คืนเงินเพื่อน 500 บาท", "ผู้รับเงิน ร้านกาแฟ 50 บาท"])
    func moneyPaidOutIsAnExpense(text: String) throws {
        #expect(NativeCaptureParser.parse(try input(text)).items.first?.kind == .expense, "\(text)")
    }

    @Test func entriesWithNoSpaceSplit() throws {
        let items = NativeCaptureParser.parse(try input("กาแฟ50บาทและขนม30บาท")).items
        #expect(items.map(\.amount) == [try ExactDecimal("50"), try ExactDecimal("30")])
    }

    @Test func aReceiptTakesItsTotal() throws {
        let text = "ร้านกาแฟดี\nเลขที่ 12345\nลาเต้ 1 แก้ว 65.00\nขนม 35.00\nยอดรวม 100.00 บาท\n12/09/69"
        let item = try #require(NativeCaptureParser.parse(try input(text, .receipt)).items.first)
        #expect(item.amount == (try ExactDecimal("100")))
        #expect(item.date == (try day(9, 12)))
        #expect(item.name == "ร้านกาแฟดี")
    }

    @Test func aLongRunOfNumberWordsDoesNotExhaustTheStack() {
        let text = String(repeating: "1พัน ", count: 20_000)
        #expect(NativeThaiText.scaled(Decimal(1), at: text.index(after: text.startIndex), in: text) != nil)
    }
}
