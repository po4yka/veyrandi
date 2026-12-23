import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
    try FinancialDate(year: 2026, month: month, day: day)
}

private func input(_ text: String, categories: [String] = []) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: .text, text: text, today: day(9, 24), localeIdentifier: "ja_JP", categoryNames: categories)
}

struct NativeCaptureJapaneseTests {
    @Test(arguments: [
        ("コーヒー500円", "500"), ("コーヒー５００円", "500"), ("ランチに￥1,200使った", "1200"),
        ("家賃8万5000円", "85000"), ("本1.5万円", "15000"), ("パン２，３００円", "2300"), ("家賃3万5千円", "35000"), ("車1千万円", "10000000"),
        ("家賃3万2,000円", "32000"),
        ("りんご3つ500円", "500"), ("ｺｰﾋｰ500円", "500"),
    ])
    func yenAmountsAreReadFromTextWithoutSpaces(text: String, amount: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == "JPY")
    }

    @Test func anIdeographicSpaceDoesNotJoinAQuantityToAPrice() throws {
        let item = try #require(NativeCaptureParser.parse(try input("牛乳\u{3000}1\u{3000}198円")).items.first)
        #expect(item.amount == nil)
        #expect(item.issues.contains(.severalAmounts))
    }

    @Test func aForeignCurrencyWordKeepsItsCurrency() throws {
        let item = try #require(NativeCaptureParser.parse(try input("ホテル50ドル")).items.first)
        #expect(item.currencyCode == "USD")
    }

    @Test(arguments: ["家3億円", "5百円", "りんご3つ"])
    func aNumberBeforeAnUnknownUnitIsNotAnAmount(text: String) throws {
        #expect(NativeCaptureParser.parse(try input(text)).items.isEmpty)
    }

    @Test func aLongChainOfMultipliersIsNotAnAmount() throws {
        let chain = "1" + String(repeating: "千", count: 500) + "円"
        #expect(NativeCaptureParser.parse(try input(chain)).items.isEmpty)
    }

    @Test func anEraDateAndARevenueStampAreRead() throws {
        let item = try #require(NativeCaptureParser.parse(try input("令和8年3月5日 収入印紙200円")).items.first)
        #expect(item.date == (try day(3, 5)))
        #expect(item.kind == .expense)
    }

    @Test func datesRepeatsAndSegmentsAreRead() throws {
        let result = NativeCaptureParser.parse(try input("昨日ランチ800円、3月5日コーヒー2杯600円。毎月ジム8000円"))
        #expect(result.items.map(\.name) == ["ランチ", "コーヒー2杯", "ジム"])
        #expect(result.items.map(\.amount) == (try ["800", "600", "8000"].map { try ExactDecimal($0) }))
        #expect(result.items.map(\.date) == [try day(9, 23), try day(3, 5), try day(9, 24)])
        #expect(result.items.last?.repeatRule == .monthly)
    }

    @Test func incomeAndACategoryInsideASentenceAreFound() throws {
        let item = try #require(
            NativeCaptureParser.parse(try input("コンビニで食費500円の返金", categories: ["食費"])).items.first)
        #expect(item.kind == .income)
        #expect(item.categoryHint == "食費")
    }

    @Test func japaneseBankColumnsAndShiftJISAreRead() throws {
        let csv = "利用日,利用店名,利用金額\n2026/03/05,コンビニ,\"1,280\"\n"
        let encoding = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.dosJapanese.rawValue)))
        let data = try #require(csv.data(using: encoding))
        #expect(NativeTextEncoding.choices(for: data).first == .shiftJIS)
        let table = try NativeDelimitedReader.read(data, name: "meisai.csv")
        #expect(table.sheets.first?.headers == ["利用日", "利用店名", "利用金額"])
        #expect(try NativeImportValues.amount("１，２８０円", decimalSeparator: ".") == ExactDecimal("1280"))
        #expect(try NativeImportValues.amount("▲¥1,280", decimalSeparator: ".") == ExactDecimal("-1280"))
        #expect(NativeImportValues.date("2026年3月5日", format: "yyyy年M月d日") == (try day(3, 5)))
    }
}
