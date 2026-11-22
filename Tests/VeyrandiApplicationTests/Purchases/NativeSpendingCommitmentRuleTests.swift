import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native spending commitment rules, pauses, cap periods, and book changes")
struct NativeSpendingCommitmentRuleTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func cap(_ period: NativeCapPeriod, _ limit: String) throws -> NativeCommitmentRule {
        .cap(category: fixture.shopping.id, period: period, limit: try fixture.money(limit))
    }

    @Test("A higher wait amount is looser and a lower one is not; another currency or kind is looser")
    func waitRule() throws {
        let wait = NativeCommitmentRule.waitAtOrAbove(try fixture.money("50.00"), days: 1)
        #expect(wait.isLooser(.waitAtOrAbove(try fixture.money("60.00"), days: 1)))
        #expect(!wait.isLooser(.waitAtOrAbove(try fixture.money("40.00"), days: 1)))
        #expect(!wait.isLooser(wait))
        #expect(wait.isLooser(.waitAtOrAbove(try Money("40.00", currency: .usd), days: 1)))
        #expect(wait.isLooser(try cap(.weekly, "100.00")))
        #expect(try cap(.weekly, "100.00").isLooser(wait))
    }

    @Test("A longer wait is stricter and applies at once; if any part is less strict, the whole edit waits 48 hours")
    func waitRuleDays() throws {
        func rule(_ amount: String, _ days: Int) throws -> NativeCommitmentRule {
            .waitAtOrAbove(try fixture.money(amount), days: days)
        }
        let wait = try rule("200.00", 14)
        #expect(!wait.isLooser(try rule("200.00", 21)))
        #expect(!wait.isLooser(try rule("150.00", 21)))
        #expect(wait.isLooser(try rule("200.00", 7)))
        #expect(wait.isLooser(try rule("150.00", 7)))
        #expect(wait.isLooser(try rule("250.00", 21)))
        let now = try fixture.berlin(10, 13, 14, 0)
        let effective = now.addingTimeInterval(NativeSpendingCommitment.looseningDelay)
        var commitment = NativeSpendingCommitment(rule: wait)
        commitment.change(to: try rule("200.00", 21), paused: false, at: now)
        #expect(commitment.rule == (try rule("200.00", 21)) && commitment.pending == nil)
        commitment.change(to: try rule("150.00", 7), paused: false, at: now)
        #expect(commitment.rule == (try rule("200.00", 21)))
        #expect(commitment.pending == .init(rule: try rule("150.00", 7), paused: false, effectiveAt: effective))
    }

    @Test("A weekly cap allows six times its amount in a month, because a month can touch six Monday weeks")
    func capRule() throws {
        #expect(try cap(.monthly, "450.00").isLooser(cap(.weekly, "100.00")))
        // November 2026 touches the weeks from 26 October to 30 November, so weekly 100.00 allows 600.00 in it.
        #expect(try cap(.monthly, "550.00").isLooser(cap(.weekly, "100.00")))
        #expect(try !cap(.monthly, "600.00").isLooser(cap(.weekly, "100.00")))
        #expect(try cap(.weekly, "100.00").isLooser(cap(.monthly, "450.00")))
        #expect(try !cap(.weekly, "100.00").isLooser(cap(.monthly, "50.00")))
        let other = NativeCommitmentRule.cap(
            category: fixture.eatingOut.id, period: .weekly, limit: try fixture.money("10.00"))
        #expect(try cap(.weekly, "100.00").isLooser(other))
        let dollars = NativeCommitmentRule.cap(
            category: fixture.shopping.id, period: .weekly, limit: try Money("10.00", currency: .usd))
        #expect(try cap(.weekly, "100.00").isLooser(dollars))
    }

    @Test("A two-month week can make a lower monthly cap less strict")
    func monthlyCapAcrossBoundary() throws {
        let now = try fixture.berlin(10, 30, 14, 0)
        let weekly = try cap(.weekly, "100")
        let monthly = try cap(.monthly, "60")
        var commitment = NativeSpendingCommitment(rule: weekly)
        commitment.change(to: monthly, paused: false, at: now)
        let effective = now.addingTimeInterval(NativeSpendingCommitment.looseningDelay)
        #expect(commitment.effectiveRule(at: effective.addingTimeInterval(-1)) == weekly)
        #expect(commitment.effectiveRule(at: effective) == monthly)
        #expect(try weekly.isLooser(cap(.monthly, "50.01")))
        #expect(try !weekly.isLooser(cap(.monthly, "50")))
    }

    @Test("A pause waits 48 hours like a raise; a resume applies at once")
    func pause() throws {
        let now = try fixture.berlin(10, 13, 14, 0)
        let effective = now.addingTimeInterval(NativeSpendingCommitment.looseningDelay)
        let rule = NativeCommitmentRule.waitAtOrAbove(try fixture.money("50.00"), days: 1)
        var commitment = NativeSpendingCommitment(rule: rule)
        commitment.change(to: rule, paused: true, at: now)
        #expect(!commitment.paused)
        #expect(commitment.pending == .init(rule: rule, paused: true, effectiveAt: effective))
        #expect(commitment.effectiveRule(at: effective.addingTimeInterval(-1)) == rule)
        #expect(commitment.effectiveRule(at: effective) == nil)
        commitment.settle(at: effective)
        #expect(commitment.paused && commitment.pending == nil)
        commitment.change(to: rule, paused: false, at: effective)
        #expect(!commitment.paused && commitment.pending == nil)
        #expect(commitment.effectiveRule(at: effective) == rule)
    }

    @Test("A wait rule below the first tier asks for a wait from its exact amount, and only while active")
    func waitRuleAmount() throws {
        let now = try fixture.berlin(10, 13, 14, 0)
        let (book, _) = try fixture.book([])
        let rates = try NativeRatesToday(
            read: fixture.entry.read(book), rates: [], today: fixture.day(10, 13), reportingCurrency: .eur)
        func days(_ price: String, _ commitment: NativeSpendingCommitment) throws -> NativeCheckLine<Int> {
            try NativeCommitments.waitDays(for: fixture.money(price), commitments: [commitment], rates: rates, at: now)
        }
        let rule = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("20.00"), days: 1))
        #expect(try days("20.00", rule) == .value(1))
        #expect(try days("19.99", rule) == .value(0))
        let paused = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("20.00"), days: 1), paused: true)
        #expect(try days("22.00", paused) == .value(0))
    }

    @Test("Weeks start on Monday, also before the reference Monday of 1 January 2001")
    func weeks() throws {
        #expect(NativePurchaseDays.weekdayIndex(try FinancialDate(year: 2001, month: 1, day: 1)) == 0)
        #expect(NativePurchaseDays.weekdayIndex(try FinancialDate(year: 2000, month: 12, day: 31)) == 6)
        #expect(NativePurchaseDays.weekdayIndex(try fixture.day(10, 18)) == 6)
        let week = try NativeCommitments.period(.weekly, containing: FinancialDate(year: 2000, month: 12, day: 31))
        #expect(
            week
                == (try FinancialDateRange(
                    start: FinancialDate(year: 2000, month: 12, day: 25),
                    end: FinancialDate(year: 2000, month: 12, day: 31))))
    }

    @Test("The book drops a commitment once its delete takes effect; an unknown identity changes nothing")
    func bookChanges() throws {
        let now = try fixture.berlin(10, 13, 14, 0)
        let effective = now.addingTimeInterval(NativeSpendingCommitment.looseningDelay)
        let wait = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("50.00"), days: 1))
        let weekly = NativeSpendingCommitment(rule: try cap(.weekly, "100.00"))
        var book = NativePurchaseBook(commitments: [wait, weekly])
        book.change(wait.id, to: nil, paused: false, at: now)
        #expect(book.commitments.map(\.id) == [wait.id, weekly.id])
        book.cancelPending(UUID())
        #expect(book.commitments.first?.pending == .init(rule: nil, paused: false, effectiveAt: effective))
        book.change(UUID(), to: nil, paused: false, at: effective)
        #expect(book.commitments == [weekly])
        book.change(weekly.id, to: try cap(.weekly, "150.00"), paused: false, at: effective)
        #expect(book.commitments.first?.pending?.rule == (try cap(.weekly, "150.00")))
        book.cancelPending(weekly.id)
        #expect(book.commitments.first?.pending == nil)
        #expect(book.commitments.first?.rule == (try cap(.weekly, "100.00")))
    }
}
