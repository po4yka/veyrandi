import Testing
import VeyrandiApplication
import VeyrandiCore

private func input(_ text: String, locale: String = "nb_NO") throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: locale)
}

private func parsed(_ text: String, locale: String = "nb_NO") throws -> NativeCaptureItem {
    try #require(NativeCaptureParser.parse(input(text, locale: locale)).items.first)
}

struct NativeCaptureNorwegianTests {
    @Test(arguments: [
        ("kaffe 12,50 kr i dag", 9, 24), ("kaffe 12,50 kr i går", 9, 23), ("kaffe 12,50 kr i forgårs", 9, 22),
        ("kaffe 12,50 kr i morgen", 9, 25), ("kaffe 12,50 kr i overmorgen", 9, 26),
        ("kaffe 12,50 kr 3. mai 2026", 5, 3), ("kaffe 12,50 kr 3. mars", 3, 3), ("kaffe 12,50 kr 3 des", 12, 3),
        ("kaffe 12,50 kr 03.08.2026", 8, 3),
    ])
    func datesAndAmounts(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "NOK")
        let year = month == 12 ? 2025 : 2026
        #expect(item.date == (try FinancialDate(year: year, month: month, day: day)))
        #expect(item.name == "kaffe")
    }

    @Test(arguments: [
        ("husleie kr 12,50", "12.50", "NOK"), ("husleie 12,- kr", "12", "NOK"), ("husleie kr 12,-", "12", "NOK"),
        ("husleie 5 kroner", "5", "NOK"), ("husleie 1 kr.", "1", "NOK"), ("husleie 12 500,00 NOK", "12500", "NOK"),
        ("husleie 2 tusen kr", "2000", "NOK"), ("husleie 2,5 mill. kr", "2500000", "NOK"),
        ("husleie 1 mrd. kroner", "1000000000", "NOK"), ("husleie 50 svenske kroner", "50", "SEK"),
        ("husleie 20 pund", "20", "GBP"), ("husleie kr12,50", "12.50", "NOK"),
        ("husleie KR.\u{00A0}12,50", "12.50", "NOK"),
    ])
    func amountForms(text: String, amount: String, currency: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == currency)
        #expect(item.name == "husleie")
    }

    @Test(arguments: [("nb_SE", "SEK"), ("nb_DK", "DKK"), ("no_NO", "NOK"), ("nn_NO", "NOK"), ("nb_US", "XXX")])
    func krFollowsTheHomeCurrency(locale: String, currency: String) throws {
        #expect(try parsed("kaffe 40 kr", locale: locale).currencyCode == currency)
    }

    @Test func repeatIncomeAndJoiners() throws {
        #expect(try parsed("husleie 9000 kr hver måned").repeatRule == .monthly)
        #expect(try parsed("husleie 9000 kr/mnd").repeatRule == .monthly)
        #expect(try parsed("lønn 30 000 kr").kind == .income)
        let items = NativeCaptureParser.parse(try input("kaffe 40 kr og brød 35 kr")).items
        #expect(items.map(\.name) == ["kaffe", "brød"])
    }
}
