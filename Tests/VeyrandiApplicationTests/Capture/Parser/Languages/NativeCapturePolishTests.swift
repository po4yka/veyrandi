import Testing
import VeyrandiApplication
import VeyrandiCore

private func input(_ text: String) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "pl_PL",
        categoryNames: [])
}

private func parsed(_ text: String) throws -> NativeCaptureItem {
    try #require(NativeCaptureParser.parse(input(text)).items.first)
}

struct NativeCapturePolishTests {
    @Test(arguments: [
        ("kawa 12,50 zł dzisiaj", 9, 24), ("kawa 12,50 zł dziś", 9, 24), ("kawa 12,50 PLN wczoraj", 9, 23),
        ("kawa 12,50 złotych przedwczoraj", 9, 22), ("kawa 12 zł 50 gr jutro", 9, 25),
        ("kawa 12,50 zł 3 października 2026 r.", 10, 3), ("kawa 12,50 zł 3 wrz 2026", 9, 3),
        ("kawa 12,50 zł 3 maja 2026 roku", 5, 3), ("kawa 12,50 zł 03.05.2026 r.", 5, 3),
    ])
    func polishDatesAmountsAndCurrencyWords(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "PLN")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "kawa")
    }

    @Test(arguments: [
        ("czynsz 1 250 zł", "1250"), ("czynsz 1\u{00A0}250,00 zł", "1250"), ("czynsz 2 tys. zł", "2000"),
        ("czynsz 1,5 mln zł", "1500000"), ("czynsz 50 groszy", "0.50"), ("czynsz 1,5 miliona zł", "1500000"),
        ("czynsz 1,5 tysiąca zł", "1500"), ("czynsz 50 gr", "0.50"), ("czynsz 12 zł i 50 gr", "12.50"),
    ])
    func polishGroupedScaledAndSmallAmounts(text: String, amount: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == "PLN")
        #expect(item.name == "czynsz")
    }

    @Test func polishAmountsThatAreNotGuessed() throws {
        #expect(try parsed("szynka 12,50 zł 50 gr").amount == nil)
        #expect(NativeCaptureParser.parse(try input("dom 2 mln pięćset tysięcy zł")).items.isEmpty)
        #expect(try parsed("hotel 100 dolarów").currencyCode == "USD")
        #expect(try parsed("przychodnia 150 zł").kind == .expense)
    }

    @Test func polishRepeatAndIncome() throws {
        #expect(try parsed("czynsz 1 250 zł co miesiąc").repeatRule == .monthly)
        #expect(try parsed("wypłata 4500 zł").kind == .income)
        #expect(try parsed("wypłata z bankomatu 200 zł").kind == .expense)
    }
}
