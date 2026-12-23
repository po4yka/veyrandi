import Testing
import VeyrandiApplication
import VeyrandiCore

private func parsed(_ text: String, locale: String = "uk_UA") throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: locale)
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureUkrainianTests {
    @Test(arguments: [
        ("кава 12,50 грн сьогодні", 9, 24), ("кава 12,50 ₴ вчора", 9, 23), ("кава 12,50 грн учора", 9, 23),
        ("UAH 12,50 кава позавчора", 9, 22), ("кава 12,50 гривень завтра", 9, 25),
        ("кава 12 грн 50 коп. 3 травня 2026", 5, 3), ("кава 12,50 грн 3 жов 2026 р.", 10, 3),
        ("кава 12,50 грн 3 листопада 2026", 11, 3), ("кава 12,50 грн 3 Грудень 2026", 12, 3),
    ])
    func ukrainianDatesAmountsAndHryvniaWords(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "UAH")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "кава")
    }

    @Test(arguments: [
        ("оренда 5 тис. грн", "5000"), ("квартира 1,5 млн грн", "1500000"),
        ("машина 1\u{00A0}250\u{00A0}000 грн", "1250000"),
        ("податок 12 тисяч гривень", "12000"), ("пакет 50 коп", "0.5"),
    ])
    func ukrainianMultipliersGroupsAndKopiykas(text: String, amount: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == "UAH")
    }

    @Test func ukrainianIncomeRepeatAndSeveralItems() throws {
        #expect(try parsed("зарплата 45 000 грн").kind == .income)
        #expect(try parsed("отримала дохід 300 грн").kind == .income)
        #expect(try parsed("інтернет 300 грн щомісяця").repeatRule == .monthly)
        let input = try NativeCaptureInput(
            source: .text, text: "купив хліб 40 грн і молоко 50 грн",
            today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "uk_UA")
        #expect(NativeCaptureParser.parse(input).items.map(\.name) == ["хліб", "молоко"])
    }
}
