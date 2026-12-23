import Testing
import VeyrandiApplication
import VeyrandiCore

private func parsed(_ text: String, categories: [String] = []) throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "hi_IN",
        categoryNames: categories)
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureHindiTests {
    @Test(arguments: [
        ("चाय ₹50 आज", 9, 24), ("चाय Rs.50 कल", 9, 23), ("चाय रु. 50 परसों", 9, 22), ("चाय 50 रुपये कल दूँगा", 9, 25),
        ("चाय ५० रुपए ३ मार्च २०२६", 3, 3), ("चाय 50 रु 5 फ़रवरी", 2, 5), ("चाय INR 50 5 फरवरी, 2026", 2, 5),
    ])
    func datesRupeesAndDevanagariDigits(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("50")))
        #expect(item.currencyCode == "INR")
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "चाय")
    }

    @Test(arguments: [
        ("किराया 1,50,000", "150000"), ("किराया ₹1,50,000.50", "150000.50"), ("किराया 5 हज़ार", "5000"),
        ("किराया 5 हजार रुपये", "5000"), ("किराया 1.5 लाख", "150000"), ("किराया 2 crore", "20000000"),
        ("किराया 1 लाख 50 हज़ार", "150000"), ("किराया 5 सौ", "500"), ("किराया 3 lakh", "300000"),
    ])
    func indianGroupingAndUnitWords(text: String, amount: String) throws {
        #expect(try parsed(text).amount == (try ExactDecimal(amount)))
    }

    @Test func repeatIncomeFillerAndCategory() throws {
        let rent = try parsed("किराया पर 12000 खर्च किए हर महीने")
        #expect(rent.name == "किराया")
        #expect(rent.repeatRule == .monthly)
        #expect(try parsed("वेतन 45000 मिला").kind == .income)
        #expect(try parsed("बिल्ली का खाना 40").kind == .expense)
        #expect(try parsed("खाना 40", categories: ["खाना"]).categoryHint == "खाना")
    }

    @Test func andSeparatesTwoRecords() throws {
        let input = try NativeCaptureInput(
            source: .voice, text: "दूध 60 रुपये और ब्रेड 40 रुपये।",
            today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "hi_IN", categoryNames: [])
        #expect(NativeCaptureParser.parse(input).items.map(\.name) == ["दूध", "ब्रेड"])
    }
}
