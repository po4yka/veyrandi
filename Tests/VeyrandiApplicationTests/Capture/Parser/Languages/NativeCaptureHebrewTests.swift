import Testing
import VeyrandiApplication
import VeyrandiCore

private func day(_ month: Int = 9, _ day: Int = 24, year: Int = 2026) throws -> FinancialDate {
    try FinancialDate(year: year, month: month, day: day)
}

private func input(_ text: String) throws -> NativeCaptureInput {
    try NativeCaptureInput(source: .text, text: text, today: day(), localeIdentifier: "he_IL", categoryNames: ["מזון"])
}

struct NativeCaptureHebrewTests {
    @Test(arguments: [
        ("קפה ₪12.50", "12.50", "ILS"), ("קפה 12.50 ₪", "12.50", "ILS"), ("טלוויזיה 1,250.50 ש״ח", "1250.50", "ILS"),
        ("קפה 50 ש\"ח", "50", "ILS"), ("קפה 5 שקלים", "5", "ILS"), ("קפה ב50 שקל", "50", "ILS"),
        ("קפה ב-50 שקלים", "50", "ILS"), ("רכב 25 אלף ₪", "25000", "ILS"), ("דירה 2 מיליון שקלים", "2000000", "ILS"),
        ("ספר 12 דולרים", "12", "USD"), ("ספר 12 אירו", "12", "EUR"), ("ספר 12 דולר קנדי", "12", "CAD"),
        ("קפה 1\u{200F},\u{200E}250\u{2069} ₪", "1250", "ILS"),
    ])
    func amountsAndCurrenciesAreRead(text: String, amount: String, code: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == code)
    }

    @Test(arguments: [
        ("24.09.2026 קפה 25 ₪", 9, 24, 2026), ("20/9/26 קפה 25 ₪", 9, 20, 2026),
        ("20 בספטמבר 2026 קפה 25 ₪", 9, 20, 2026), ("ב-5 בינואר קפה 25 ₪", 1, 5, 2026),
        ("30 בדצמבר קפה 25 ₪", 12, 30, 2025), ("אתמול קפה 25 ₪", 9, 23, 2026), ("שלשום קפה 25 ₪", 9, 22, 2026),
        ("קפה 25 ₪ היום", 9, 24, 2026),
    ])
    func datesAreRead(text: String, month: Int, dayOfMonth: Int, year: Int) throws {
        let items = NativeCaptureParser.parse(try input(text)).items
        #expect(items.count == 1)
        #expect(items.first?.date == (try day(month, dayOfMonth, year: year)))
        #expect(items.first?.name == "קפה")
    }

    @Test(arguments: [
        "קפה 50 אגורות", "קפה 12 שקלים ו-50 אגורות", "רכב 5 אלף ו-300 ₪", "2 מיליון וחצי", "קפה 12 ₪ ו-50 אגורות",
        "קפה 12 שקל 50 אגורות", "רכב 5 אלף שלוש מאות ₪",
    ])
    func splitAmountsAreNotGuessed(text: String) throws {
        #expect(NativeCaptureParser.parse(try input(text)).items.allSatisfy { $0.amount == nil })
    }

    @Test(arguments: ["מס הכנסה 500 ₪", "החזר משכנתא 500 ₪"])
    func paymentsAreNotIncome(text: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.kind == .expense)
    }

    @Test func incomeAndCategory() throws {
        let salary = try #require(NativeCaptureParser.parse(try input("המשכורת 12,000 ₪")).items.first)
        #expect(salary.kind == .income)
        let repayment = try #require(NativeCaptureParser.parse(try input("החזר הלוואה 500 ₪")).items.first)
        #expect(repayment.kind == .expense)
        let food = try #require(NativeCaptureParser.parse(try input("שילמתי על המזון 30 ₪")).items.first)
        #expect(food.categoryHint == "מזון")
    }
}
