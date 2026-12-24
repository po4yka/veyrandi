import Testing
import VeyrandiApplication
import VeyrandiCore

private func parsed(_ text: String, _ locale: String) throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 12, day: 24), localeIdentifier: locale)
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureNordicBoundaryTests {
    @Test(arguments: [
        ("Lunch 5/12 - 20 $", "en_US", "20", 24), ("Rohr 3/4 - 25,50 €", "de_DE", "25.50", 24),
        ("Taxi 20 € wir mussten eilen", "de_DE", "20", 24), ("pizza 100 kr i aftes", "da_DK", "100", 23),
        ("pizza 100 kr i aften", "da_DK", "100", 24),
    ])
    func wordsOfOneLanguageKeepTheAmountAndTheDay(text: String, locale: String, amount: String, day: Int) throws {
        let item = try parsed(text, locale)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.date == (try FinancialDate(year: 2026, month: 12, day: day)))
    }

    @Test(arguments: [
        ("pizza 100 kr i går kveld", "nb_NO", "pizza"), ("pizza 100 kr i går morges", "nb_NO", "pizza"),
        ("pizza 100 kr i går aftes", "da_DK", "pizza"), ("obiad 45 zł 5 maj 2026 r.", "pl_PL", "obiad"),
        ("obiad 45 zł 5 maj 2026 roku", "pl_PL", "obiad"),
    ])
    func aLongDateLeavesNoWordInTheName(text: String, locale: String, name: String) throws {
        #expect(try parsed(text, locale).name == name)
    }

    @Test func aGermanShortWordIsNotSwedishMoney() throws {
        #expect(try parsed("Werbespot 30 Sek", "de_DE").currencyCode != "SEK")
        #expect(try parsed("kaffe 30 sek", "sv_SE").currencyCode == "SEK")
    }

    @Test func earlierInTheWeekIsNotARepeat() throws {
        #expect(try parsed("middag 200 kr tidligere i uken", "nb_NO").repeatRule == nil)
        #expect(try parsed("middag 200 kr hver uke", "nb_NO").repeatRule == .weekly)
    }

    @Test(arguments: [
        ("Å betale:500,00 kr", "nb_NO"), ("At betale:500,00 kr", "da_DK"), ("Att betala:500,00 kr", "sv_SE"),
        ("Maksettavaa:500,00 €", "fi_FI"),
    ])
    func aTotalDirectlyBeforeTheNumberIsAnAmount(text: String, locale: String) throws {
        #expect(try parsed(text, locale).amount == (try ExactDecimal("500")))
    }
}
