import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// Similar purchases in other currencies and with the same payee (calculation rules, section 1). Today is 22 Oct 2026,
/// so the 90-day window starts on 25 Jul.
@Suite("Native similar purchases: other currencies, the same payee, and one count for each record")
struct NativePurchaseSimilarTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    func similar(
        _ book: LedgerBook, price: Money, category: EntityID<VeyrandiCore.Category>? = nil,
        payees: Set<EntityID<Counterparty>> = [], reporting: Currency? = nil, rates: [ExchangeRateBasis] = []
    ) throws -> NativeCheckLine<NativeSimilarPurchases> {
        let input = NativePurchaseCheckInput(
            price: price, category: category, payees: payees, reportingCurrency: reporting)
        return try NativePurchaseChecks.evaluate(
            input, read: fixture.entry.read(book), rates: rates, book: NativePurchaseBook(),
            today: fixture.day(10, 22), commitments: Date()
        ).similar
    }

    @Test("A USD expense and a USD refund convert with the rate of today and net; the exact sum rounds once")
    func otherCurrencyWithRate() throws {
        let (book, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "20.01", day: fixture.day(10, 5), category: fixture.shopping, currency: .usd),
            .init(
                amount: "10.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund,
                currency: .usd),
        ])
        let rate = try fixture.rate(.usd, .eur, "0.92", on: fixture.day(10, 22))
        // 30.00 + 20.01 × 0.92 − 10.00 × 0.92 = 30.00 + 18.4092 − 9.20 = 39.2092, shown as 39.21.
        let line = try similar(book, price: fixture.money("20.00"), category: fixture.shopping.id, rates: [rate])
        #expect(line == .value(.init(count: 2, total: .value(try fixture.money("39.21")))))
    }

    @Test("Without a rate the count stays and the net total is unavailable and names USD, also for a refund alone")
    func otherCurrencyWithoutRate() throws {
        let (book, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "20.00", day: fixture.day(10, 5), category: fixture.shopping, currency: .usd),
        ])
        let usd = NativeMissingRate(sources: [.usd], target: .eur, asOf: try fixture.day(10, 22))
        let line = try similar(book, price: fixture.money("20.00"), category: fixture.shopping.id)
        #expect(line == .value(.init(count: 2, total: .missingRate(usd))))

        let (refund, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(
                amount: "5.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund,
                currency: .usd),
        ])
        let refunded = try similar(refund, price: fixture.money("20.00"), category: fixture.shopping.id)
        #expect(refunded == .value(.init(count: 1, total: .missingRate(usd))))
    }

    @Test("The total is in the reporting currency, so a USD price with no rate leaves the EUR total available")
    func reportingCurrencyNotThePrice() throws {
        let (book, _) = try fixture.book([
            .init(amount: "40.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "10.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund),
        ])
        let line = try similar(
            book, price: Money("50.00", currency: .usd), category: fixture.shopping.id, reporting: .eur)
        #expect(line == .value(.init(count: 1, total: .value(try fixture.money("30.00")))))
    }

    @Test("Without a reporting currency, a USD price totals EUR records in USD with a EUR to USD rate")
    func priceInOtherCurrency() throws {
        let (book, _) = try fixture.book([
            .init(amount: "40.00", day: fixture.day(10, 2), category: fixture.shopping),
            .init(amount: "10.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund),
        ])
        let rate = try fixture.rate(.eur, .usd, "1.10", on: fixture.day(10, 22))
        // 40.00 × 1.10 − 10.00 × 1.10 = 44.00 − 11.00 = 33.00 USD.
        let line = try similar(
            book, price: Money("50.00", currency: .usd), category: fixture.shopping.id, rates: [rate])
        #expect(line == .value(.init(count: 1, total: .value(try Money("33.00", currency: .usd)))))
    }

    @Test("The same payee in another category counts; a record that matches both, or has two parts, counts once")
    func samePayee() throws {
        let (book, _) = try fixture.book(
            [
                .init(amount: "12.00", day: fixture.day(10, 1), category: fixture.shopping),
                .init(amount: "18.00", day: fixture.day(10, 3), category: fixture.eatingOut, payee: fixture.store),
                .init(amount: "7.00", day: fixture.day(10, 4), category: fixture.shopping, payee: fixture.store),
                // Another payee in another category, and an income of the payee, do not match.
                .init(amount: "5.00", day: fixture.day(10, 6), category: fixture.eatingOut, payee: fixture.cafe),
                .init(
                    amount: "500.00", day: fixture.day(10, 7), category: fixture.salary, payee: fixture.store,
                    purpose: .income),
                .init(
                    amount: "3.00", day: fixture.day(10, 8), category: fixture.eatingOut, payee: fixture.store,
                    purpose: .refund),
            ], extra: [try fixture.twoParts("4.00", "6.00", day: fixture.day(10, 10), category: fixture.shopping)])
        let store = NativePurchaseEnvelopes.payees(named: "STORE", in: book)
        #expect(store == [fixture.store.id])
        // 12.00 + 18.00 + 7.00 + (4.00 + 6.00) − 3.00 = 44.00 in four records.
        let line = try similar(book, price: fixture.money("20.00"), category: fixture.shopping.id, payees: store)
        #expect(line == .value(.init(count: 4, total: .value(try fixture.money("44.00")))))
    }

    @Test("A subcategory counts with its parent, and its refund nets; the parent and a sibling do not count for it")
    func subcategories() throws {
        let (book, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 1), category: fixture.shopping),
            .init(amount: "40.00", day: fixture.day(10, 2), category: fixture.clothes),
            .init(amount: "8.00", day: fixture.day(10, 3), category: fixture.clothes, purpose: .refund),
            .init(amount: "99.00", day: fixture.day(10, 4), category: fixture.eatingOut),
        ])
        // Shopping: 30.00 + 40.00 − 8.00 = 62.00 in two records.
        let parent = try similar(book, price: fixture.money("20.00"), category: fixture.shopping.id)
        #expect(parent == .value(.init(count: 2, total: .value(try fixture.money("62.00")))))
        // Clothes: the parent's 30.00 does not count for its child.
        let child = try similar(book, price: fixture.money("20.00"), category: fixture.clothes.id)
        #expect(child == .value(.init(count: 1, total: .value(try fixture.money("32.00")))))
    }

    @Test("A payee without a category still has a line; with neither the line asks for a category")
    func payeeWithoutCategory() throws {
        let (book, _) = try fixture.book([
            .init(amount: "12.00", day: fixture.day(10, 1), category: fixture.shopping),
            .init(amount: "18.00", day: fixture.day(10, 3), category: fixture.eatingOut, payee: fixture.store),
            .init(amount: "7.00", day: fixture.day(10, 4), payee: fixture.store),
            .init(amount: "3.00", day: fixture.day(10, 8), payee: fixture.store, purpose: .refund),
        ])
        // 18.00 + 7.00 − 3.00 = 22.00 in two records; an uncategorized record of the payee also counts.
        let line = try similar(book, price: fixture.money("20.00"), payees: [fixture.store.id])
        #expect(line == .value(.init(count: 2, total: .value(try fixture.money("22.00")))))
        #expect(NativePurchaseEnvelopes.payees(named: "Bakery", in: book).isEmpty)
        #expect(try similar(book, price: fixture.money("20.00")) == .unavailable(.chooseCategory))
    }

    @Test("A refund alone in the window shows count 0 and a net total of 0.00, not a negative amount")
    func refundAloneFloors() throws {
        let (book, _) = try fixture.book([
            .init(amount: "25.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund)
        ])
        let line = try similar(book, price: fixture.money("20.00"), category: fixture.shopping.id)
        #expect(line == .value(.init(count: 0, total: .value(try fixture.money("0.00")))))
    }

    @Test("Several currencies without a rate are each named, sorted by code; the count stays")
    func severalMissing() throws {
        let (book, _) = try fixture.book([
            .init(amount: "20.00", day: fixture.day(10, 5), category: fixture.shopping, currency: .usd),
            .init(amount: "10.00", day: fixture.day(10, 6), category: fixture.shopping, currency: fixture.pound),
        ])
        let line = try similar(book, price: fixture.money("20.00"), category: fixture.shopping.id)
        let missing = NativeMissingRate(sources: [fixture.pound, .usd], target: .eur, asOf: try fixture.day(10, 22))
        #expect(line == .value(.init(count: 2, total: .missingRate(missing))))
    }

    @Test("An archived record keeps its financial effect, so it counts, as in a cap")
    func archivedRecord() throws {
        let (book, _) = try fixture.book([
            .init(amount: "15.00", day: fixture.day(10, 3), category: fixture.shopping, state: .archived),
            .init(amount: "5.00", day: fixture.day(10, 4), category: fixture.shopping),
        ])
        let line = try similar(book, price: fixture.money("20.00"), category: fixture.shopping.id)
        #expect(line == .value(.init(count: 2, total: .value(try fixture.money("20.00")))))
    }
}
