import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// Cap status with F-035 budget logic: the category and its subcategories, consumption parts, actuals up to today, and
/// conversion with the rate of today.
@Suite("Native cap status: period, actuals up to today, subcategories, fees, and other currencies")
struct NativeCapStatusTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    func status(
        _ book: LedgerBook, limit: String, today: FinancialDate, rates: [ExchangeRateBasis]? = []
    ) throws -> NativeCapStatus {
        try NativeCommitments.status(
            fixture.shopping.id, period: .monthly, limit: fixture.money(limit), read: fixture.entry.read(book),
            rates: rates, today: today)
    }

    @Test("A monthly cap nets its category up to today; an actual after today does not count; equal is not over")
    func monthlyStatus() throws {
        let (book, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 1), category: fixture.shopping),
            // After today (20 Oct): accepted, but outside the spending of today.
            .init(amount: "25.00", day: fixture.day(10, 31), category: fixture.shopping),
            .init(amount: "10.00", day: fixture.day(10, 20), category: fixture.shopping, purpose: .refund),
            .init(amount: "99.00", day: fixture.day(9, 30), category: fixture.shopping),
            .init(amount: "7.00", day: fixture.day(9, 30), category: fixture.shopping, purpose: .refund),
            .init(amount: "40.00", day: fixture.day(10, 2), category: fixture.eatingOut),
            .init(amount: "5.00", day: fixture.day(10, 3), category: fixture.eatingOut, purpose: .refund),
        ])
        let monthly = try status(book, limit: "100.00", today: fixture.day(10, 20))
        #expect(monthly.period == (try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))))
        // 30.00 − 10.00 = 20.00; the 25.00 of 31 Oct waits for its day.
        #expect(monthly.spent == .value(try fixture.money("20.00")))
        #expect(monthly.over == nil)
        #expect(monthly.left == (try fixture.money("80.00")))
        let exact = try status(book, limit: "20.00", today: fixture.day(10, 20))
        #expect(exact.over == nil)
        #expect(exact.left == (try fixture.money("0.00")))
        let lastDay = try status(book, limit: "100.00", today: fixture.day(10, 31))
        #expect(lastDay.spent == .value(try fixture.money("45.00")))
    }

    @Test("A refund on its own date takes net spending from over the cap to under it")
    func refundClearsOver() throws {
        let (book, _) = try fixture.book([
            .init(amount: "60.00", day: fixture.day(10, 5), category: fixture.shopping),
            .init(amount: "15.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund),
        ])
        let refunded = try status(book, limit: "50.00", today: fixture.day(10, 14))
        #expect(refunded.spent == .value(try fixture.money("45.00")))
        #expect(refunded.over == nil)
        #expect(refunded.left == (try fixture.money("5.00")))
    }

    @Test("A subcategory expense and a fee in the category count in the cap, as in the budget")
    func subcategoryAndFee() throws {
        let (book, _) = try fixture.book([
            .init(amount: "40.00", day: fixture.day(10, 2), category: fixture.clothes),
            .init(amount: "5.00", day: fixture.day(10, 3), category: fixture.shopping, purpose: .fee),
            .init(amount: "8.00", day: fixture.day(10, 4), category: fixture.clothes, purpose: .refund),
        ])
        // 40.00 + 5.00 − 8.00 = 37.00.
        let cap = try status(book, limit: "100.00", today: fixture.day(10, 14))
        #expect(cap.spent == .value(try fixture.money("37.00")))
        #expect(cap.left == (try fixture.money("63.00")))
    }

    @Test("An archived actual still counts in the cap, as in the budget")
    func archivedActual() throws {
        let (book, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "15.00", day: fixture.day(10, 3), category: fixture.shopping, state: .archived),
        ])
        // 30.00 + 15.00: archiving keeps the financial effect.
        let cap = try status(book, limit: "100.00", today: fixture.day(10, 14))
        #expect(cap.spent == .value(try fixture.money("45.00")))
        #expect(cap.left == (try fixture.money("55.00")))
    }

    @Test("A cap converts a USD expense and a USD refund to the limit currency with the rate of today")
    func otherCurrencyWithRate() throws {
        let (book, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "20.00", day: fixture.day(10, 5), category: fixture.shopping, currency: .usd),
            .init(
                amount: "10.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund,
                currency: .usd),
        ])
        let rate = try fixture.rate(.usd, .eur, "0.92", on: fixture.day(10, 14))
        let converted = try status(book, limit: "100.00", today: fixture.day(10, 14), rates: [rate])
        // 30.00 + 20.00 × 0.92 − 10.00 × 0.92 = 30.00 + 18.40 − 9.20 = 39.20.
        #expect(converted.spent == .value(try fixture.money("39.20")))
        #expect(converted.left == (try fixture.money("60.80")))
    }

    @Test("A USD expense without a rate names the USD to EUR rate of today and gives neither left nor over")
    func otherCurrencyWithoutRate() throws {
        let (book, _) = try fixture.book([
            .init(amount: "120.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "20.00", day: fixture.day(10, 5), category: fixture.shopping, currency: .usd),
        ])
        let missing = try status(book, limit: "100.00", today: fixture.day(10, 14))
        let usd = NativeMissingRate(sources: [.usd], target: .eur, asOf: try fixture.day(10, 14))
        #expect(missing.spent == .missingRate(usd))
        #expect(missing.over == nil)
        #expect(missing.left == nil)
    }

    @Test("December ends on the 31st and the next year is outside it; over the cap leaves nothing left")
    func decemberStatus() throws {
        let (book, _) = try fixture.book([
            .init(amount: "60.00", day: fixture.day(12, 31), category: fixture.shopping),
            .init(amount: "5.00", day: FinancialDate(year: 2027, month: 1, day: 1), category: fixture.shopping),
        ])
        let december = try status(book, limit: "50.00", today: fixture.day(12, 31))
        #expect(december.period == (try FinancialDateRange(start: fixture.day(12, 1), end: fixture.day(12, 31))))
        #expect(december.over == (try fixture.money("10.00")))
        #expect(december.left == nil)
    }

    @Test("A refund larger than the expenses floors spent at 0.00, so the amount left equals the cap")
    func refundFloors() throws {
        let (book, _) = try fixture.book([
            .init(amount: "20.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "50.00", day: fixture.day(10, 5), category: fixture.shopping, purpose: .refund),
        ])
        let floored = try status(book, limit: "100.00", today: fixture.day(10, 14))
        #expect(floored.spent == .value(try fixture.money("0.00")))
        #expect(floored.left == (try fixture.money("100.00")))
        #expect(floored.over == nil)
    }

    @Test("Only the final sum floors: a refund and a later expense in the period net to 30.00")
    func laterExpenseNets() throws {
        let (book, _) = try fixture.book([
            .init(amount: "50.00", day: fixture.day(10, 2), category: fixture.shopping, purpose: .refund),
            .init(amount: "80.00", day: fixture.day(10, 5), category: fixture.shopping),
        ])
        let netted = try status(book, limit: "100.00", today: fixture.day(10, 14))
        #expect(netted.spent == .value(try fixture.money("30.00")))
        #expect(netted.left == (try fixture.money("70.00")))
    }

    @Test("Several currencies without a rate are each named, sorted by code")
    func severalMissing() throws {
        let (book, _) = try fixture.book([
            .init(amount: "20.00", day: fixture.day(10, 5), category: fixture.shopping, currency: .usd),
            .init(amount: "10.00", day: fixture.day(10, 6), category: fixture.shopping, currency: fixture.pound),
        ])
        let missing = try status(book, limit: "100.00", today: fixture.day(10, 14))
        let rate = NativeMissingRate(sources: [fixture.pound, .usd], target: .eur, asOf: try fixture.day(10, 14))
        #expect(missing.spent == .missingRate(rate))
    }

    @Test("After a failed read of the currency settings a foreign record names no rate; a cap in one currency works")
    func failedCurrencyRead() throws {
        let (mixed, _) = try fixture.book([
            .init(amount: "20.00", day: fixture.day(10, 5), category: fixture.shopping, currency: .usd)
        ])
        let foreign = try status(mixed, limit: "100.00", today: fixture.day(10, 14), rates: nil)
        #expect(foreign.spent == .currencySettingsUnavailable)
        #expect(foreign.left == nil)
        #expect(foreign.over == nil)
        let (plain, _) = try fixture.book([
            .init(amount: "20.00", day: fixture.day(10, 5), category: fixture.shopping)
        ])
        let same = try status(plain, limit: "100.00", today: fixture.day(10, 14), rates: nil)
        #expect(same.spent == .value(try fixture.money("20.00")))
    }
}
