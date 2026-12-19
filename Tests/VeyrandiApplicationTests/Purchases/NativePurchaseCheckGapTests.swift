import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase check gaps, similar purchases, parts, and the merchant guess")
struct NativePurchaseCheckGapTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    @Test("Without a budget the envelope and the allowance name the fix; similar purchases count 90 days to today")
    func noBudget() throws {
        let (book, _) = try fixture.book([
            .init(amount: "40.00", day: fixture.day(10, 10), category: fixture.shopping),
            .init(amount: "25.50", day: fixture.day(8, 3), category: fixture.shopping),
            .init(amount: "99.00", day: fixture.day(8, 2), category: fixture.shopping),
            .init(amount: "15.00", day: fixture.day(11, 1), category: fixture.shopping),
            .init(amount: "30.00", day: fixture.day(10, 10), category: fixture.eatingOut),
        ])
        let read = try fixture.entry.read(book)
        let input = NativePurchaseCheckInput(
            price: try fixture.money("100.00"), category: fixture.shopping.id, repeats: .weekly)
        let check = try NativePurchaseChecks.evaluate(
            input, read: read, rates: [], book: NativePurchaseBook(), today: fixture.day(10, 31), commitments: Date())
        #expect(check.envelope == .unavailable(.noBudget))
        #expect(check.allowance == .unavailable(.noBudget))
        #expect(check.similar == .value(.init(count: 2, total: .value(try fixture.money("65.50")))))
        #expect(check.yearlyCost == (try fixture.money("5200.00")))
        #expect(check.parts == nil)

        let none = NativePurchaseCheckInput(price: try fixture.money("100.00"), repeats: .yearly)
        let uncategorized = try NativePurchaseChecks.evaluate(
            none, read: read, rates: [], book: NativePurchaseBook(), today: fixture.day(10, 31), commitments: Date())
        #expect(uncategorized.allowance == .unavailable(.chooseCategory))
        #expect(uncategorized.yearlyCost == (try fixture.money("100.00")))
    }

    @Test("Similar purchases: a refund in the category reduces the net total and does not add to the count")
    func similarRefunds() throws {
        let (book, ids) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(9, 2), category: fixture.shopping),
            .init(amount: "45.00", day: fixture.day(9, 20), category: fixture.shopping),
            .init(amount: "25.00", day: fixture.day(10, 5), category: fixture.shopping),
            .init(amount: "25.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund),
            .init(amount: "10.00", day: fixture.day(10, 9), category: fixture.eatingOut, purpose: .refund),
        ])
        let input = NativePurchaseCheckInput(price: try fixture.money("20.00"), category: fixture.shopping.id)
        let check = try NativePurchaseChecks.evaluate(
            input, read: try fixture.entry.read(book), rates: [], book: NativePurchaseBook(),
            today: fixture.day(10, 22), commitments: Date())
        #expect(check.similar == .value(.init(count: 3, total: .value(try fixture.money("75.00")))))
        #expect(
            try NativePurchaseChecks.similarRecords(input, ledger: book, today: fixture.day(10, 22))
                == [ids[2], ids[1], ids[0]])

        let (larger, _) = try fixture.book([
            .init(amount: "40.00", day: fixture.day(10, 10), category: fixture.shopping),
            .init(amount: "50.00", day: fixture.day(10, 12), category: fixture.shopping, purpose: .refund),
        ])
        let negative = try NativePurchaseChecks.evaluate(
            input, read: try fixture.entry.read(larger), rates: [], book: NativePurchaseBook(),
            today: fixture.day(10, 22), commitments: Date())
        #expect(negative.similar == .value(.init(count: 1, total: .value(try fixture.money("0.00")))))
    }

    @Test("Parts in the check: a schedule with stated terms; missing fees or fees in another currency are gaps")
    func parts() throws {
        let (book, _) = try fixture.book([])
        let read = try fixture.entry.read(book)
        let price = try fixture.money("100.00")
        let stated = try NativePayInParts(
            count: 2, firstPayment: fixture.day(11, 5), fees: fixture.money("4.00"), interest: fixture.money("0"))
        let check = try NativePurchaseChecks.evaluate(
            .init(price: price, parts: stated), read: read, rates: [], book: NativePurchaseBook(),
            today: fixture.day(10, 31), commitments: Date())
        guard case .value(let preview) = try #require(check.parts) else {
            Issue.record("No schedule")
            return
        }
        #expect(preview.totalPaid == (try fixture.money("104.00")))
        #expect(preview.extraCost == (try fixture.money("4.00")))
        #expect(preview.payments.map(\.total) == [try fixture.money("52.00"), try fixture.money("52.00")])
        #expect(preview.payments.map(\.day) == [try fixture.day(11, 5), try fixture.day(12, 5)])

        let open = try NativePayInParts(count: 2, firstPayment: fixture.day(11, 5), fees: nil, interest: nil)
        let missing = try NativePurchaseChecks.evaluate(
            .init(price: price, parts: open), read: read, rates: [], book: NativePurchaseBook(),
            today: fixture.day(10, 31), commitments: Date())
        #expect(missing.parts == .unavailable(.parts(.enterFees)))

        let dollars = try NativePayInParts(
            count: 2, firstPayment: fixture.day(11, 5), fees: Money("4.00", currency: .usd),
            interest: fixture.money("0"))
        let other = try NativePurchaseChecks.evaluate(
            .init(price: price, parts: dollars), read: read, rates: [], book: NativePurchaseBook(),
            today: fixture.day(10, 31), commitments: Date())
        #expect(other.parts == .unavailable(.parts(.otherCurrency)))
    }

    @Test("A budget without a limit is no envelope; after the last period the envelope stays, no days are left")
    func budgetBoundaries() throws {
        let budget = try NativeBudgetPaceFixture()
        let shopping = try budget.category("Shopping")
        let rules = [BudgetSelection(categories: [shopping.reference])]
        let price = try Money("90.00", currency: .eur)
        let input = NativePurchaseCheckInput(price: price, category: shopping.record.id)

        let unlimited = try budget.read(budget.plan(limit: nil, rules: rules), [], categories: [shopping.record])
        let open = try NativePurchaseChecks.evaluate(
            input, read: unlimited, rates: [], book: NativePurchaseBook(),
            today: budget.day(9, 20), commitments: Date())
        #expect(open.envelope == .unavailable(.noBudget))

        let limited = try budget.read(budget.plan(limit: "50", rules: rules), [], categories: [shopping.record])
        let late = try NativePurchaseChecks.evaluate(
            input, read: limited, rates: [], book: NativePurchaseBook(), today: budget.day(11, 15), commitments: Date())
        guard case .value(let envelope) = late.envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(envelope.envelope.period.end == (try budget.day(10, 31)))
        #expect(envelope.after == (try budget.eur("-40.00")))
        #expect(late.allowance == .unavailable(.noCurrentPeriod))
    }

    @Test("The merchant guess is the category of the latest categorized expense of a payee with that name")
    func merchantCategory() throws {
        let (book, _) = try fixture.book([
            .init(amount: "12.00", day: fixture.day(10, 1), category: fixture.shopping, payee: fixture.store),
            .init(amount: "18.00", day: fixture.day(10, 5), category: fixture.eatingOut, payee: fixture.store),
            .init(amount: "22.00", day: fixture.day(10, 9), payee: fixture.store),
            .init(
                amount: "500.00", day: fixture.day(10, 12), category: fixture.salary, payee: fixture.store,
                purpose: .income),
            .init(amount: "9.00", day: fixture.day(10, 20), category: fixture.shopping),
        ])
        #expect(NativePurchaseEnvelopes.category(forMerchant: "STORE", ledger: book) == fixture.eatingOut.id)
        #expect(NativePurchaseEnvelopes.category(forMerchant: "Cafe", ledger: book) == nil)
        #expect(NativePurchaseEnvelopes.category(forMerchant: "Bakery", ledger: book) == nil)
    }
}

extension NativePurchaseCheckGapTests {
    @Test("The answer is one named gap without a category, and the budget answer with one")
    func answer() throws {
        let (book, _) = try fixture.book([
            .init(amount: "40.00", day: fixture.day(10, 10), category: fixture.shopping)
        ])
        let read = try fixture.entry.read(book)
        let none = NativePurchaseCheckInput(price: try fixture.money("1200.00"))
        let uncategorized = try NativePurchaseChecks.evaluate(
            none, read: read, rates: [], book: NativePurchaseBook(), today: fixture.day(10, 31), commitments: Date())
        #expect(uncategorized.answer == .gap(.chooseCategory))
        let shopping = NativePurchaseCheckInput(price: try fixture.money("1200.00"), category: fixture.shopping.id)
        let unbudgeted = try NativePurchaseChecks.evaluate(
            shopping, read: read, rates: [], book: NativePurchaseBook(), today: fixture.day(10, 31),
            commitments: Date())
        #expect(unbudgeted.answer == .gap(.noBudget))
    }
}
