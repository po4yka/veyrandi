import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePurchaseReviewMinimumTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func eligible(
        _ amount: String, _ currency: Currency, reporting: Currency? = .eur, rates: [ExchangeRateBasis]
    ) throws -> Bool {
        let (book, _) = try fixture.book([
            .init(amount: amount, day: fixture.day(10, 10), category: fixture.shopping, currency: currency)
        ])
        let purchases = NativePurchaseBook(settings: .init(reviewCategories: [fixture.shopping.id]))
        return try !NativePurchaseReviews.eligible(
            ledger: book, book: purchases, reportingCurrency: reporting, rates: rates, today: fixture.day(10, 20)
        ).isEmpty
    }

    @Test func anExpenseInAnotherCurrencyComparesAtTheRateOfToday() throws {
        let pound = try Currency(code: "GBP")
        let rates = [
            try fixture.rate(.usd, .eur, "0.50", on: fixture.day(10, 20)),
            try fixture.rate(pound, .eur, "1.25", on: fixture.day(10, 20)),
        ]
        #expect(try !eligible("60.00", .usd, rates: rates))
        #expect(try eligible("100.00", .usd, rates: rates))
        #expect(try eligible("49.00", pound, rates: rates))
        #expect(try !eligible("39.99", pound, rates: rates))
    }

    @Test func withNoRateTheExpenseQualifies() throws {
        #expect(try eligible("1.00", .usd, rates: []))
        #expect(try eligible("1.00", .usd, rates: [try fixture.rate(.usd, .eur, "0.50", on: fixture.day(10, 21))]))
    }

    @Test func withNoReportingCurrencyTheAmountComparesInItsOwnCurrency() throws {
        #expect(try eligible("50.00", .usd, reporting: nil, rates: []))
        #expect(try !eligible("49.99", .usd, reporting: nil, rates: []))
    }
}
