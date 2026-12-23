import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

private func parsed(_ text: String, locale: String = "vi_VN", categories: [String] = []) throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: locale,
        categoryNames: categories)
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureVietnameseTests {
    @Test(arguments: [
        ("cà phê 50k", "50000"), ("cà phê 50 nghìn", "50000"), ("cà phê 50 ngàn", "50000"),
        ("cà phê 50 nghin", "50000"), ("cà phê 1,5 triệu", "1500000"), ("cà phê 1.5 trieu", "1500000"),
        ("cà phê 1tr5", "1500000"), ("cà phê 1tr250", "1250000"), ("cà phê 1 triệu rưỡi", "1500000"),
        ("cà phê 1 triệu 500 nghìn", "1500000"), ("cà phê 2 tỷ", "2000000000"), ("cà phê 45.000", "45000"),
    ])
    func vietnameseAmountForms(text: String, amount: String) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.name == "cà phê")
        #expect(item.issues.isEmpty)
    }

    @Test(arguments: [
        ("cà phê 45.000đ", "VND"), ("cà phê 45.000 ₫", "VND"), ("cà phê 45.000 VND", "VND"),
        ("cà phê 45 nghìn đồng", "VND"), ("cà phê 2 triệu đô", "USD"), ("cà phê 5 đô la", "USD"),
    ])
    func vietnameseCurrencies(text: String, code: String) throws {
        let item = try parsed(text)
        #expect(item.currencyCode == code)
        #expect(item.name == "cà phê")
    }

    @Test(arguments: [
        ("phở 50k hôm nay", 2026, 9, 24), ("phở 50k hôm qua", 2026, 9, 23), ("phở 50k hom kia", 2026, 9, 22),
        ("phở 50k 20/9", 2026, 9, 20), ("phở 50k ngày 25/9", 2025, 9, 25), ("phở 50k 3 tháng 9", 2026, 9, 3),
        ("phở 50k ngày 3 tháng 9 năm 2024", 2024, 9, 3), ("phở 50k 03/09/2026", 2026, 9, 3),
    ])
    func vietnameseDates(text: String, year: Int, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.date == (try FinancialDate(year: year, month: month, day: day)))
        #expect(item.amount == (try ExactDecimal("50000")))
        #expect(item.name == "phở")
    }

    @Test func monthsAndYearsInANameAreNotAmounts() throws {
        let rent = try parsed("tiền nhà tháng 9 5 triệu")
        #expect(rent.amount == (try ExactDecimal("5000000")))
        #expect(rent.name == "tiền nhà tháng 9")
        #expect(try parsed("internet hằng tháng 5 triệu").repeatRule == .monthly)
    }

    @Test func decomposedTextIncomeAndCategory() throws {
        let decomposed = "lương 15 triệu hôm qua".decomposedStringWithCanonicalMapping
        let salary = try parsed(decomposed)
        #expect(salary.kind == .income)
        #expect(salary.amount == (try ExactDecimal("15000000")))
        #expect(salary.date == (try FinancialDate(year: 2026, month: 9, day: 23)))
        #expect(try parsed("Ăn uống 80k", categories: ["ăn uống"]).categoryHint == "ăn uống")
    }

    @Test func otherLanguagesKeepTheirReading() throws {
        let item = try parsed("coffee 1/2 price 5", locale: "en_US")
        #expect(item.date == (try FinancialDate(year: 2026, month: 9, day: 24)))
    }
}
