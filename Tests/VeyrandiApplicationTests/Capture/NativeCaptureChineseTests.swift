import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func parse(
    _ text: String, _ source: NativeCaptureSource = .text, locale: String = "zh_CN"
) throws -> NativeCaptureResult {
    NativeCaptureParser.parse(
        try NativeCaptureInput(
            source: source, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: locale,
            categoryNames: ["餐饮"]))
}

private let chineseEncoding = String.Encoding(
    rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))

struct NativeCaptureChineseTests {
    @Test(arguments: [
        ("午饭35元", "35", "CNY"), ("打车花了20块", "20", "CNY"), ("咖啡¥18.5", "18.5", "CNY"),
        ("房租1.2万元", "12000", "CNY"), ("电影３５元", "35", "CNY"), ("人民币50买书", "50", "CNY"),
        ("酒店200美元", "200", "USD"), ("寿司3000日元", "3000", "JPY"), ("手机2千元", "2000", "CNY"),
        ("20块打车", "20", "CNY"), ("¥3000日元", "3000", "JPY"), ("房租1，234元", "1234", "CNY"),
        ("余额支付35元咖啡", "35", "CNY"), ("打车20块走了3.5公里", "20", "CNY"),
    ])
    func anAmountIsReadFromTextWithoutSpaces(text: String, amount: String, code: String) throws {
        let item = try #require(try parse(text).items.first)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == code)
    }

    @Test func aYenSignOutsideChinaAndJapanStaysUnknown() throws {
        let item = try #require(try parse("lunch ¥35", locale: "en_US").items.first)
        #expect(item.currencyCode == NativeCaptureParser.unknownCurrencyCode)
    }

    @Test(arguments: [
        ("昨天午饭35元", 9, 23), ("前天午饭35元", 9, 22), ("9月3日午饭35元", 9, 3), ("2026年9月5日午饭35元", 9, 5),
        ("2026/09/06 午饭35元", 9, 6),
    ])
    func aChineseDateIsRead(text: String, month: Int, day: Int) throws {
        let item = try #require(try parse(text).items.first)
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.amount == (try ExactDecimal("35")))
    }

    @Test func sentencesSplitAndKeepTheirNameKindAndRepeat() throws {
        let items = try parse("每月房租3000元，收到工资8000元，餐饮花了25元").items
        #expect(items.map(\.kind) == [.expense, .income, .expense])
        #expect(items.first?.repeatRule == .monthly)
        #expect(items.first?.name == "房租")
        #expect(items.last?.categoryHint == "餐饮")
    }

    @Test func aCardNumberIsNotAnAmountAndAFutureDateStays() throws {
        let card = try parse("您尾号1234的储蓄卡，9月3日消费35元").items
        #expect(card.map(\.amount) == [try ExactDecimal("35")])
        let due = try #require(try parse("10月1日交房租3000元").items.first)
        #expect(due.date == (try FinancialDate(year: 2026, month: 10, day: 1)))
        #expect(due.issues.contains(.futureDate))
    }

    @Test func aWalletFileKeepsTheDirectionAndCurrencyOfEachRow() throws {
        let text = "交易时间,收/支,金额(元)\n2026-09-01 12:00:00,支出,¥35.00\n2026-09-02 12:00:00,收入,¥50.00\n"
        let sheet = try #require(try NativeDelimitedReader.read(Data(text.utf8), name: "w.csv").sheets.first)
        #expect(sheet.rows.map { Array($0.suffix(2)) } == [["-35.00", "CNY"], ["50.00", "CNY"]])
    }

    @Test func aCountOfThingsIsNotAPrice() throws {
        let item = try #require(try parse("3个苹果15元").items.first)
        #expect(item.amount == (try ExactDecimal("15")))
    }

    @Test func aBankFileWithChineseTextAndColumnNamesIsRead() throws {
        let text = "交易时间,金额(元),备注\n2026-09-01 12:00:00,¥35.00,午饭\n"
        let data = try #require(text.data(using: chineseEncoding))
        #expect(NativeTextEncoding.choices(for: data).first == .gb18030)
        #expect(try NativeImportValues.amount("１,２３５.00", decimalSeparator: ".") == ExactDecimal("1235"))
        #expect(NativeImportValues.date("2026-09-01 12:00:00", format: "yyyy-MM-dd HH:mm:ss") != nil)
    }

    @Test(arguments: [
        ("午餐120元", "午餐", "120", "TWD"), ("午餐１２０元", "午餐", "120", "TWD"), ("咖啡NT$80", "咖啡", "80", "TWD"),
        ("機票HK$1,200", "機票", "1200", "HKD"), ("晚餐花了350塊", "晚餐", "350", "TWD"),
        ("房租1.5萬", "房租", "15000", nil), ("車款3萬5000元", "車款", "35000", "TWD"),
        ("美金30訂閱", "訂閱", "30", "USD"),
    ])
    func amountsWithoutSpaces(text: String, name: String, amount: String, currency: String?) throws {
        let item = try #require(try parse(text, locale: "zh_TW").items.first)
        #expect(item.name == name)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == currency)
    }

    @Test(arguments: [
        ("2026年9月3日午餐120元", 9, 3), ("民國115年9月3日午餐120元", 9, 3), ("115/09/03 午餐120元", 9, 3),
        ("9月3號午餐120元", 9, 3), ("昨天午餐120元", 9, 23), ("前天午餐120元", 9, 22),
    ])
    func dates(text: String, month: Int, dayOfMonth: Int) throws {
        let item = try #require(try parse(text, locale: "zh_TW").items.first)
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: dayOfMonth)))
        #expect(item.amount == (try ExactDecimal("120")))
        #expect(item.name == "午餐")
    }

    @Test func punctuationSplitsEntriesAndWordsMarkIncomeAndRepeats() throws {
        let items = try parse("薪水50000元，房租每月15000元。", locale: "zh_TW").items
        #expect(items.map(\.kind) == [.income, .expense])
        #expect(items.map(\.repeatRule) == [nil, .monthly])
    }

    @Test func aReceiptTotalIsFoundByItsWord() throws {
        let item = try #require(try parse("好咖啡\n2杯 拿鐵 180\n總計：180元", .receipt, locale: "zh_TW").items.first)
        #expect(item.name == "好咖啡")
        #expect(item.amount == (try ExactDecimal("180")))
    }
}
