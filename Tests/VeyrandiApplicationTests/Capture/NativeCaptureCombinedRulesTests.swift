import Testing
import VeyrandiApplication
import VeyrandiCore

private func parse(
    _ text: String, _ source: NativeCaptureSource = .text, locale: String = "en_US"
) throws -> NativeCaptureResult {
    NativeCaptureParser.parse(
        try NativeCaptureInput(
            source: source, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: locale,
            categoryNames: []))
}

struct NativeCaptureCombinedRulesTests {
    @Test(arguments: [
        "1万2百円", "3万8千5百円", "3千5百円", "1万2元", "1万零500元", "1万五百元", "1亿2000万元", "1億2000万円",
        "1.2 万元", "3毛5", "尾号：1234", "花了3百多元", "收入3百万啊", "5毛多", "花了20百餘元",
    ])
    func aNumberThatIsNotFullyUnderstoodIsNotAnAmount(text: String) throws {
        for locale in ["zh_CN", "ja_JP", "en_US"] {
            #expect(try parse(text, locale: locale).items.isEmpty)
        }
    }

    @Test(arguments: [
        ("房租1，234，567元", "1234567"), ("120 百貨公司", "120"), ("120百貨公司", "120"), ("300 千层蛋糕", "300"),
        ("100 万达", "100"), ("50 毛巾", "50"), ("5毛钱", "0.5"), ("午餐：35元", "35"), ("价格：35元", "35"),
        ("3塊蛋糕150元", "150"),
    ])
    func oneExactAmountIsRead(text: String, amount: String) throws {
        let items = try parse(text, locale: "zh_TW").items
        #expect(items.map(\.amount) == [try ExactDecimal(amount)])
    }

    @Test(arguments: [
        ("今年9月3日午饭35元", 2026), ("去年9月3日午饭35元", 2025), ("26年9月3日午饭35元", 2026),
        ("25年9月3日午饭35元", 2025),
    ])
    func aDateWithAYearWordIsRead(text: String, year: Int) throws {
        let item = try #require(try parse(text, locale: "zh_CN").items.first)
        #expect(item.date == (try FinancialDate(year: year, month: 9, day: 3)))
    }

    @Test(arguments: [
        ("it_IT", "dom 20 settembre\nBar 4,50\nsab 19 settembre\nPane 2,00"),
        ("pt_BR", "dom 20 setembro\nBar 4,50\nsab 19 setembro\nPane 2,00"),
    ])
    func aDomHeadingDatesItsRows(locale: String, text: String) throws {
        let items = try parse(text, .receipt, locale: locale).items
        #expect(items.first?.date == (try FinancialDate(year: 2026, month: 9, day: 20)))
    }

    @Test func aShortJoinerSplitsOnlyItsOwnLanguage() throws {
        #expect(try parse("vitamin e pills 5").items.map(\.name) == ["vitamin e pills"])
        #expect(try parse("gen y magazine 4").items.map(\.name) == ["gen y magazine"])
        #expect(try parse("10 caffè e 5 pane", locale: "it_IT").items.count == 2)
    }

    @Test func aBonusWordCountsOnlyInItsOwnLanguage() throws {
        #expect(try parse("Prime 14.99").items.first?.kind == .expense)
        #expect(try parse("prime 500", locale: "fr_FR").items.first?.kind == .income)
        #expect(try parse("prim 500", locale: "tr_TR").items.first?.kind == .income)
    }

    @Test func hierIsYesterdayOnlyInFrench() throws {
        let item = try #require(try parse("Kaffee hier 3 Euro", locale: "en_DE").items.first)
        #expect(item.date == (try FinancialDate(year: 2026, month: 9, day: 24)))
    }

    @Test func aSingularRealIsBrazilianInPortuguese() throws {
        #expect(try parse("1 real chicle", locale: "pt_PT").items.first?.currencyCode == "BRL")
    }

    @Test func anIdeographicSpaceBeforeACurrencyKeepsIt() throws {
        #expect(try parse("午餐 120\u{3000}元", locale: "zh_TW").items.first?.currencyCode == "TWD")
    }

    @Test func aCountInJapaneseTextIsNotAnAmountInAnyHome() throws {
        let items = try parse("2回 ランチ500円").items
        #expect(items.map(\.amount) == [try ExactDecimal("500")])
    }
}
