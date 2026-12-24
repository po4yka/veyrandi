import Testing
import VeyrandiApplication
import VeyrandiCore

private func items(_ text: String, locale: String = "sv_SE") throws -> [NativeCaptureItem] {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: locale)
    return NativeCaptureParser.parse(input).items
}

private func parsed(_ text: String, locale: String = "sv_SE") throws -> NativeCaptureItem {
    try #require(items(text, locale: locale).first)
}

struct NativeCaptureSwedishTests {
    @Test(arguments: [
        ("kaffe 12,50 kr idag", 9, 24), ("kaffe 12,50 kr i dag", 9, 24), ("kaffe 12,50 kr igår", 9, 23),
        ("kaffe 12,50 kr i går", 9, 23), ("kaffe 12,50 kr i förrgår", 9, 22), ("kaffe 12,50 kr imorgon", 9, 25),
        ("kaffe 12,50 kr i övermorgon", 9, 26), ("kaffe 12,50 kr 3 maj 2026", 5, 3),
        ("kaffe 12,50 kr den 3 augusti 2026", 8, 3), ("kaffe 12,50 kr 3:e maj", 5, 3),
        ("kaffe 12,50 kr 3 okt 2026", 10, 3), ("kaffe 12,50 kr 2026-08-03", 8, 3),
    ])
    func datesAndAmounts(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "SEK")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "kaffe")
    }

    @Test(arguments: [
        ("hyra 1 250 kr", "1250"), ("hyra 12:50 kr", "12.50"), ("hyra 12:-", "12"), ("hyra 1 200:-", "1200"),
        ("hyra 129:90", "129.90"), ("hyra 5 kronor", "5"), ("hyra 2 tusen kr", "2000"), ("hyra 5 tkr", "5000"),
        ("hyra 2,5 mnkr", "2500000"), ("hyra 3 miljoner kronor", "3000000"), ("hyra SEK 12 500,00", "12500"),
    ])
    func amountForms(text: String, amount: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.name == "hyra")
    }

    @Test func aTimeOfDayIsNotAnAmount() throws {
        #expect(try items("möte kl 12:50").isEmpty)
        #expect(try parsed("lunch 12:30 95 kr").amount == (try ExactDecimal("95")))
    }

    @Test(arguments: ["lunch 12:30 SEK 95", "lunch 95,00 SEK 12:30", "lunch kl 12.30 95 kr"])
    func aTimeBesideAPriceStaysATime(text: String) throws {
        #expect(try parsed(text).amount == (try ExactDecimal("95")))
    }

    @Test(arguments: [
        ("godis 50 öre", "0.50"), ("kaffe 12 kronor och 50 öre", "12.50"), ("soffa 1.200:-", "1200"),
        ("kaffe 40 sek", "40"), ("hyra 3 maj 2000 kr", "2000"), ("kaffe 12:–", "12"),
    ])
    func rarerAmountForms(text: String, amount: String) throws {
        #expect(try parsed(text).amount == (try ExactDecimal(amount)))
    }

    @Test func slashAndYearRepeats() throws {
        #expect(try parsed("film 99 kr/mån").repeatRule == .monthly)
        #expect(try parsed("försäkring 1200 kr per år").repeatRule == .yearly)
    }

    @Test(arguments: [("sv_SE", "SEK"), ("nb_NO", "NOK"), ("da_DK", "DKK")])
    func krFollowsTheHomeCurrency(locale: String, code: String) throws {
        #expect(try parsed("kaffe 40 kr", locale: locale).currencyCode == code)
    }

    @Test func kronorAreSwedishInFinland() throws {
        #expect(try parsed("kaffe 40 kronor", locale: "sv_FI").currencyCode == "SEK")
        #expect(try parsed("kaffe 4 euro", locale: "sv_FI").currencyCode == "EUR")
    }

    @Test func repeatIncomeAndJoiners() throws {
        #expect(try parsed("hyra 900 kr varje månad").repeatRule == .monthly)
        #expect(try parsed("lön 25 000 kr").kind == .income)
        #expect(try items("kaffe 30 kr och bröd 40 kr").map(\.name) == ["kaffe", "bröd"])
    }
}
