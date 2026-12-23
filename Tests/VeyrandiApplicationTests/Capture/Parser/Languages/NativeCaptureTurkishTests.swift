import Testing
import VeyrandiApplication
import VeyrandiCore

private func parsed(_ text: String, categories: [String] = []) throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "tr_TR",
        categoryNames: categories)
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureTurkishTests {
    @Test(arguments: [
        ("kahve 12,50 TL bugün", 9, 24), ("kahve 12,50 ₺ dün", 9, 23), ("TL 12,50 kahve ÖNCEKİ GÜN", 9, 22),
        ("kahve 12,50 lira YARIN", 9, 25), ("kahve 12,50 TL 3 Mayıs 2026", 5, 3), ("kahve 12,50 TL 3 EKİM 2026", 10, 3),
        ("kahve 12,50 TL 3 Aralık 2026", 12, 3),
    ])
    func turkishDatesAmountsAndLiraWords(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("12.50")))
        #expect(item.currencyCode == "TRY")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "kahve")
    }

    @Test func turkishGroupedAmountRepeatIncomeAndDottedCategory() throws {
        let rent = try parsed("kira 1.250 TL HER AY")
        #expect(rent.amount == (try ExactDecimal("1250")))
        #expect(rent.repeatRule == .monthly)
        #expect(try parsed("MAAŞ 45.000 TL").kind == .income)
        #expect(try parsed("İÇECEK 40 TL", categories: ["içecek"]).categoryHint == "içecek")
    }
}
