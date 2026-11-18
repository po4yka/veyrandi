import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The review minimum is 50.00 of the reporting currency. The raw number of another currency does not decide.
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
        // 60.00 USD is 30.00 EUR: a larger number, but below the minimum.
        #expect(try !eligible("60.00", .usd, rates: rates))
        // 100.00 USD is 50.00 EUR: at the minimum.
        #expect(try eligible("100.00", .usd, rates: rates))
        // 49.00 GBP is 61.25 EUR: a smaller number, but above the minimum.
        #expect(try eligible("49.00", pound, rates: rates))
        #expect(try !eligible("39.99", pound, rates: rates))
    }

    @Test func withNoRateTheExpenseQualifies() throws {
        #expect(try eligible("1.00", .usd, rates: []))
        // A rate dated after today is not known yet.
        #expect(try eligible("1.00", .usd, rates: [try fixture.rate(.usd, .eur, "0.50", on: fixture.day(10, 21))]))
    }

    @Test func withNoReportingCurrencyTheAmountComparesInItsOwnCurrency() throws {
        #expect(try eligible("50.00", .usd, reporting: nil, rates: []))
        #expect(try !eligible("49.99", .usd, reporting: nil, rates: []))
    }
}
