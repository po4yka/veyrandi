import Testing
import VeyrandiApplication
import VeyrandiCore

private func parsed(_ text: String) throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "nl_NL")
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureDutchTests {
    @Test(arguments: [
        ("koffie € 12,50 vandaag", 9, 24), ("koffie € 12,50 gisteren", 9, 23), ("koffie 12,50 euro eergisteren", 9, 22),
        ("koffie € 12,50 morgen", 9, 25), ("koffie € 12,50 overmorgen", 9, 26), ("koffie € 12,50 3 mei 2026", 5, 3),
        ("koffie € 12,50 3 maart 2026", 3, 3), ("koffie € 12,50 3 mrt 2026", 3, 3),
        ("koffie € 12,50 03-08-2026", 8, 3),
        ("koffie € 12,50 03-08-26", 8, 3), ("koffie € 12,50 3de mei 2026", 5, 3),
    ])
    func dutchDatesAndAmounts(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "EUR")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "koffie")
    }

    @Test(arguments: [
        ("huur 1.250 euro", "1250"), ("huur € 12,-", "12"), ("huur 5 euro", "5"), ("huur 2 duizend euro", "2000"),
        ("huur € 2,5 mln.", "2500000"), ("huur 12.500,00 EUR", "12500"),
    ])
    func dutchAmountForms(text: String, amount: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == "EUR")
        #expect(item.name == "huur")
    }

    @Test func dutchMorningIsNotTomorrow() throws {
        #expect(try parsed("koffie deze morgen 3 euro").date == (try FinancialDate(year: 2026, month: 9, day: 24)))
    }

    @Test func dutchRepeatIncomeAndJoiners() throws {
        #expect(try parsed("huur 900 euro per maand").repeatRule == .monthly)
        #expect(try parsed("salaris 2.500 euro").kind == .income)
        let input = try NativeCaptureInput(
            source: .text, text: "koffie 3 euro en brood 4 euro", today: FinancialDate(year: 2026, month: 9, day: 24),
            localeIdentifier: "nl_BE")
        #expect(NativeCaptureParser.parse(input).items.map(\.name) == ["koffie", "brood"])
    }
}
