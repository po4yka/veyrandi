import Testing
import VeyrandiApplication
import VeyrandiCore

private func input(_ text: String, locale: String = "da_DK") throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 12, day: 24), localeIdentifier: locale)
}

private func parsed(_ text: String, locale: String = "da_DK") throws -> NativeCaptureItem {
    try #require(NativeCaptureParser.parse(input(text, locale: locale)).items.first)
}

struct NativeCaptureDanishTests {
    @Test(arguments: [
        ("kaffe 12,50 kr. i dag", 12, 24), ("kaffe 12,50 kr. i går", 12, 23), ("kaffe 12,50 kr. i forgårs", 12, 22),
        ("kaffe 12,50 kr. i morgen", 12, 25), ("kaffe 12,50 kr. 24.11.2026", 11, 24),
        ("kaffe 12,50 kr. 24/11-2026", 11, 24), ("kaffe 12,50 kr. 24-11-2026", 11, 24),
        ("kaffe 12,50 kr. 3. maj 2026", 5, 3), ("kaffe 12,50 kr. 3. marts 2026", 3, 3),
        ("kaffe kr. 12,50 i dag", 12, 24), ("kaffe DKK 12,50", 12, 24),
    ])
    func danishDatesAndAmounts(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "DKK")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "kaffe")
    }

    @Test(arguments: [
        ("husleje 1.250 kr.", "1250"), ("husleje 12,- kr.", "12"), ("husleje 5 kroner", "5"),
        ("husleje 2 tusind kr.", "2000"), ("husleje 2 t.kr.", "2000"), ("husleje 2,5 mio. kr.", "2500000"),
        ("husleje 1,5 mia. kroner", "1500000000"), ("husleje 12.500,00 DKK", "12500"),
    ])
    func danishAmountForms(text: String, amount: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == "DKK")
        #expect(item.name == "husleje")
    }

    @Test(arguments: [("da_DK", "DKK"), ("nb_NO", "NOK"), ("sv_SE", "SEK"), ("de_DE", "XXX")])
    func theSharedKroneSignFollowsTheHomeCurrency(locale: String, code: String) throws {
        #expect(try parsed("kaffe 30 kr.", locale: locale).currencyCode == code)
    }

    @Test func danishRepeatIncomeAndJoiners() throws {
        #expect(try parsed("husleje 9.000 kr. hver måned").repeatRule == .monthly)
        #expect(try parsed("forsikring 900 kr. om året").repeatRule == .yearly)
        #expect(try parsed("løn 25.000 kr.").kind == .income)
        let items = NativeCaptureParser.parse(try input("kaffe 30 kr. og brød 40 kr.")).items
        #expect(items.map(\.name) == ["kaffe", "brød"])
    }
}
