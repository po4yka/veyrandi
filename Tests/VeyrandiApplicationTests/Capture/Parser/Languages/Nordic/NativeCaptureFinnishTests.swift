import Testing
import VeyrandiApplication
import VeyrandiCore

private func parsed(_ text: String) throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "fi_FI")
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureFinnishTests {
    @Test(arguments: [
        ("kahvi 12,50 € tänään", 9, 24), ("kahvi 12,50 € eilen", 9, 23), ("kahvi 12,50 € toissapäivänä", 9, 22),
        ("kahvi 12,50 € huomenna", 9, 25), ("kahvi 12,50 € 24.12.2026", 12, 24),
        ("kahvi 12,50 € 3. joulukuuta 2026", 12, 3), ("kahvi 12,50 € 3 marraskuussa 2026", 11, 3),
        ("kahvi 12,50 € joulukuun 3. päivänä 2026", 12, 3),
    ])
    func finnishDatesAndAmounts(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "EUR")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "kahvi")
    }

    @Test(arguments: [
        ("vuokra 1 250 euroa", "1250"), ("vuokra 5 euroa", "5"), ("vuokra 5 eurolla", "5"),
        ("vuokra 2 tuhatta euroa", "2000"), ("vuokra 2,5 milj. euroa", "2500000"),
        ("vuokra 3 mrd. €", "3000000000"), ("vuokra 12 500,00 EUR", "12500"),
    ])
    func finnishAmountForms(text: String, amount: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == "EUR")
        #expect(item.name == "vuokra")
    }

    @Test func finnishRepeatIncomeAndJoiners() throws {
        #expect(try parsed("vuokra 900 euroa kuukausittain").repeatRule == .monthly)
        #expect(try parsed("palkka 2 500 euroa").kind == .income)
        let input = try NativeCaptureInput(
            source: .text, text: "kahvi 3 euroa ja leipä 4 euroa",
            today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "fi_FI")
        #expect(NativeCaptureParser.parse(input).items.map(\.name) == ["kahvi", "leipä"])
    }
}
