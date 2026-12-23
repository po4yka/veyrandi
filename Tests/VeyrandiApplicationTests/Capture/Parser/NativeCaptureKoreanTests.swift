import Testing
import VeyrandiApplication
import VeyrandiCore

private func day(_ month: Int = 9, _ day: Int = 24, year: Int = 2026) throws -> FinancialDate {
    try FinancialDate(year: year, month: month, day: day)
}

private func input(
    _ text: String, _ source: NativeCaptureSource = .text, categories: [String] = []
) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: source, text: text, today: day(), localeIdentifier: "ko_KR", categoryNames: categories)
}

struct NativeCaptureKoreanTests {
    @Test(arguments: [
        ("커피 5000원", "5000"), ("커피 5,000원을 샀어요", "5000"), ("커피 ₩5,000", "5000"), ("점심 1만원", "10000"),
        ("점심 1.5만 원", "15000"), ("택시 1만 5천원", "15000"), ("가방 12만3,000원", "123000"),
        ("집 1억 2천만원", "120000000"), ("커피 5천", "5000"), ("커피5000원 썼어", "5000"),
    ])
    func wonAmountsAreReadWithTheirUnits(text: String, amount: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == (text == "커피 5천" ? nil : "KRW"))
        #expect(!item.name.contains("원"), "\(item.name)")
    }

    @Test(arguments: [
        ("2026년 9월 20일 커피 5000원", 9, 20, 2026), ("2026.09.20 커피 5000원", 9, 20, 2026),
        ("9월 20일에 커피 5000원", 9, 20, 2026), ("12월 30일 커피 5000원", 12, 30, 2025),
        ("어제는 커피 5000원", 9, 23, 2026), ("그저께 커피 5000원", 9, 22, 2026),
    ])
    func koreanDatesAreRead(text: String, month: Int, dayOfMonth: Int, year: Int) throws {
        let items = NativeCaptureParser.parse(try input(text)).items
        #expect(items.count == 1)
        #expect(items.first?.date == (try day(month, dayOfMonth, year: year)))
        #expect(items.first?.name == "커피")
    }

    @Test func particlesRepeatsIncomeAndCategoriesAreRead() throws {
        let rent = try #require(
            NativeCaptureParser.parse(try input("매달 월세를 70만원 냈어요", categories: ["월세"])).items.first)
        #expect(rent.repeatRule == .monthly)
        #expect(rent.name == "월세")
        #expect(rent.categoryHint == "월세")
        let salary = try #require(NativeCaptureParser.parse(try input("월급이 300만원 입금")).items.first)
        #expect(salary.kind == .income)
        let two = NativeCaptureParser.parse(try input("커피 5000원 그리고 빵 3000원")).items
        #expect(two.map(\.amount) == [try ExactDecimal("5000"), try ExactDecimal("3000")])
    }

    @Test func aWordThatOnlyStartsLikeACurrencyOrADateIsNotOne() throws {
        #expect(NativeCaptureParser.parse(try input("원두 5000원두")).items.isEmpty)
        #expect(NativeCaptureParser.parse(try input("12월 3천번")).items.isEmpty)
    }

    @Test(arguments: [
        ("택시 1만 5천원이었다", "15000"), ("택시 1만 5,000원이었습니다", "15000"), ("점심 1만 9/20", "10000"),
        ("점심 1만 2026.09.20", "10000"), ("커피 4,50유로", "4.5"), ("택시 15 200원", "15200"), ("커피 5000원썼어", "5000"),
    ])
    func endingsNeighboursAndSeparatorsDoNotChangeTheAmount(text: String, amount: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.amount == (try ExactDecimal(amount)))
    }

    @Test func twoAmountsAreNeverReducedToOneInSilence() throws {
        let item = try #require(NativeCaptureParser.parse(try input("커피 5000원이랑 빵 3000원")).items.first)
        #expect(item.amount == nil)
        #expect(item.issues.contains(.severalAmounts))
    }

    @Test func yearsRepeatsAndIncomeWordsAreNotGuessed() throws {
        let past = try #require(NativeCaptureParser.parse(try input("25년 3월 5일 커피 5000원")).items.first)
        #expect(past.date == (try day(3, 5, year: 2025)))
        let cleaning = try #require(NativeCaptureParser.parse(try input("2주마다 청소 5만원")).items.first)
        #expect(cleaning.repeatRule == .unclear)
        #expect(cleaning.amount == (try ExactDecimal("50000")))
        for text in ["수입맥주 5000원", "월급날 치킨 2만원", "마사지 받았어요 5만원"] {
            #expect(NativeCaptureParser.parse(try input(text)).items.first?.kind == .expense)
        }
        #expect(NativeCaptureParser.parse(try input("새마을 식당 2만원")).items.first?.name == "새마을 식당")
    }

    @Test func aReceiptTotalIsFound() throws {
        let item = try #require(
            NativeCaptureParser.parse(try input("행복마트\n2026.09.20\n우유 2,000원\n합계 7,000원", .receipt)).items.first)
        #expect(item.amount == (try ExactDecimal("7000")))
        #expect(item.date == (try day(9, 20)))
        #expect(item.name == "행복마트")
    }
}
