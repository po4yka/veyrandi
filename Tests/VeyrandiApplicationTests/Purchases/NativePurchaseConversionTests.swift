import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// A price in another currency converts with a rate of today before each combined line (calculation rules, section 1,
/// Currency). The envelope is 50.00 EUR on 20 Sep, with 11 days left in its period.
@Suite("Native purchase check: a price in another currency in the envelope, work hours, and the wait tier")
struct NativePurchaseConversionTests {
    let fixture: NativePurchaseFixture
    let budget: NativeBudgetPaceFixture
    let shopping: NativeBudgetPaceFixture.Named
    let read: FinancialEngineRead
    let today: FinancialDate
    /// 0.92 EUR for each USD on 20 Sep.
    let rate: ExchangeRateBasis

    init() throws {
        fixture = try NativePurchaseFixture()
        budget = try NativeBudgetPaceFixture()
        shopping = try budget.category("Shopping")
        let plan = try budget.plan(limit: "50", rules: [BudgetSelection(categories: [shopping.reference])])
        read = try budget.read(plan, [], categories: [shopping.record])
        today = try budget.day(9, 20)
        rate = try fixture.rate(.usd, .eur, "0.92", on: today)
    }

    func dollars(_ amount: String) throws -> Money { try Money(amount, currency: .usd) }

    func check(
        _ price: Money, category: Bool = true, reporting: Currency? = .eur, rates: [ExchangeRateBasis]? = nil,
        book: NativePurchaseBook = NativePurchaseBook()
    ) throws -> NativePurchaseCheck {
        let input = NativePurchaseCheckInput(
            price: price, category: category ? shopping.record.id : nil, reportingCurrency: reporting)
        return try NativePurchaseChecks.evaluate(
            input, read: read, rates: rates ?? [rate], book: book, today: today, commitments: Date())
    }

    @Test("90.00 USD at 0.92 is 82.80 EUR, so 50.00 - 82.80 is over by 32.80, and the allowance is 0.00")
    func envelopeOver() throws {
        let line = try check(dollars("90.00"))
        guard case .value(let envelope) = line.envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(envelope.after == (try fixture.money("-32.80")))
        #expect(line.allowance == .value(.init(days: 11, perDay: try fixture.money("0.00"))))
    }

    @Test("20.00 USD is 18.40 EUR: 31.60 left over 11 days is 2.87 a day; the price rounds once to minor units")
    func envelopeLeft() throws {
        let line = try check(dollars("20.00"))
        guard case .value(let envelope) = line.envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(envelope.after == (try fixture.money("31.60")))
        #expect(line.allowance == .value(.init(days: 11, perDay: try fixture.money("2.87"))))
        // 1.63 × 0.92 = 1.4996, which rounds to 1.50.
        guard case .value(let small) = try check(dollars("1.63")).envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(small.after == (try fixture.money("48.50")))
    }

    @Test("Without a rate the envelope, the allowance, work hours, and the wait name the rate of today")
    func noRate() throws {
        var book = NativePurchaseBook()
        book.settings.payPerHour = try fixture.money("18.00")
        let line = try check(dollars("90.00"), rates: [], book: book)
        let gap = NativeCheckLine<Int>.unavailable(
            .missingRate(.init(sources: [.usd], target: .eur, asOf: today)))
        let missing = NativeCheckGap.missingRate(.init(sources: [.usd], target: .eur, asOf: today))
        #expect(line.envelope == .unavailable(missing))
        #expect(line.allowance == .unavailable(missing))
        #expect(line.workHours == .unavailable(missing))
        #expect(line.waitDays == gap)
    }

    @Test("Work hours divide the exact converted price: there is one rounding, after the division")
    func hoursExact() throws {
        var book = NativePurchaseBook()
        book.settings.payPerHour = try fixture.money("10.00")
        // 1.63 × 0.92 = 1.4996; ÷ 10.00 = 0.14996, so 0.1. A price rounded first, 1.50, would give 0.15 and then 0.2.
        #expect(try check(dollars("1.63"), book: book).workHours == .value(try ExactDecimal("0.1")))
        // 90.00 × 0.92 = 82.80; ÷ 18.00 = 4.6.
        book.settings.payPerHour = try fixture.money("18.00")
        #expect(try check(dollars("90.00"), book: book).workHours == .value(try ExactDecimal("4.6")))
        book.settings.payPerHour = nil
        #expect(try check(dollars("90.00"), rates: [], book: book).workHours == .unavailable(.setPayBasis))
    }

    @Test("The tier uses the price in the reporting currency, compared exactly at the 25.00 boundary")
    func waitTier() throws {
        // 105.00 × 0.92 = 96.60, below 100.00, though the USD amount is above it.
        #expect(try check(dollars("105.00")).waitDays == .value(1))
        // With no reporting currency the tier reads the price currency.
        #expect(try check(dollars("105.00"), reporting: nil).waitDays == .value(7))
        let even = try fixture.rate(.usd, .eur, "0.80", on: today)
        #expect(try check(dollars("31.25"), rates: [even]).waitDays == .value(1))
        #expect(try check(dollars("31.24"), rates: [even]).waitDays == .value(0))
        // 27.17 × 0.92 = 24.9964, below 25.00, though it displays as 25.00.
        #expect(try check(dollars("27.17")).waitDays == .value(0))
        #expect(try check(dollars("27.18")).waitDays == .value(1))
    }

    @Test("A wait rule in EUR applies to a USD price with a rate")
    func waitRuleWithRate() throws {
        let rule = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("20.00")))
        let book = NativePurchaseBook(commitments: [rule])
        // 21.74 × 0.92 = 20.0008 and 21.73 × 0.92 = 19.9916.
        #expect(try check(dollars("21.74"), book: book).waitDays == .value(1))
        #expect(try check(dollars("21.73"), book: book).waitDays == .value(0))
    }

    @Test("With no tier wait, a rule without a rate makes the wait unavailable; a tier with a wait needs no rule")
    func waitRuleWithoutRate() throws {
        let rule = NativeSpendingCommitment(rule: .waitAtOrAbove(try Money("10.00", currency: fixture.pound)))
        let book = NativePurchaseBook(commitments: [rule])
        // 20.00 is below the first tier, so only the rule can ask for a wait, and it has no rate.
        let line = try check(try fixture.money("20.00"), rates: [], book: book)
        let missing = NativeMissingRate(sources: [.eur], target: fixture.pound, asOf: today)
        #expect(line.waitDays == .unavailable(.missingRate(missing)))
        // 50.00 already waits 1 day, and the rule cannot change that.
        #expect(try check(try fixture.money("50.00"), rates: [], book: book).waitDays == .value(1))
        // A paused rule asks for nothing, so it needs no rate.
        let paused = NativeSpendingCommitment(
            rule: .waitAtOrAbove(try Money("10.00", currency: fixture.pound)), paused: true)
        let open = try check(try fixture.money("20.00"), rates: [], book: NativePurchaseBook(commitments: [paused]))
        #expect(open.waitDays == .value(0))
    }

    @Test("A met rule gives the wait even when another rule lacks a rate; no met rule with a lacking rule is a gap")
    func twoWaitRules() throws {
        let euros = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("10.00")))
        let pounds = NativeSpendingCommitment(rule: .waitAtOrAbove(try Money("10.00", currency: fixture.pound)))
        let book = NativePurchaseBook(commitments: [euros, pounds])
        // 20.00 EUR is below the first tier and at or above the EUR rule. The GBP rule cannot change that.
        #expect(try check(fixture.money("20.00"), rates: [], book: book).waitDays == .value(1))
        // The order of the rules does not matter: a rule in CHF sorts first and lacks a rate.
        let francs = NativeSpendingCommitment(rule: .waitAtOrAbove(try Money("10.00", currency: Currency(code: "CHF"))))
        let first = NativePurchaseBook(commitments: [francs, euros])
        #expect(try check(fixture.money("20.00"), rates: [], book: first).waitDays == .value(1))
        // 5.00 EUR is below the EUR rule, so the GBP rule could still ask for a wait.
        let missing = NativeMissingRate(sources: [.eur], target: fixture.pound, asOf: today)
        #expect(try check(fixture.money("5.00"), rates: [], book: book).waitDays == .unavailable(.missingRate(missing)))
    }
}
