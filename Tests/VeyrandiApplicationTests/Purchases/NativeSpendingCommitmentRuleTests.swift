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
        let wait = NativeCommitmentRule.waitAtOrAbove(try fixture.money("50.00"))
        #expect(wait.isLooser(.waitAtOrAbove(try fixture.money("60.00"))))
        #expect(!wait.isLooser(.waitAtOrAbove(try fixture.money("40.00"))))
        #expect(!wait.isLooser(wait))
        #expect(wait.isLooser(.waitAtOrAbove(try Money("40.00", currency: .usd))))
        #expect(wait.isLooser(try cap(.weekly, "100.00")))
        #expect(try cap(.weekly, "100.00").isLooser(wait))
    }

    @Test("A cap compares weekly and monthly limits")
    func capRule() throws {
        #expect(try cap(.monthly, "450.00").isLooser(cap(.weekly, "100.00")))
        #expect(try !cap(.monthly, "600.00").isLooser(cap(.weekly, "100.00")))
        #expect(try cap(.weekly, "100.00").isLooser(cap(.monthly, "450.00")))
        #expect(try !cap(.weekly, "100.00").isLooser(cap(.monthly, "100.00")))
        let other = NativeCommitmentRule.cap(
            category: fixture.eatingOut.id, period: .weekly, limit: try fixture.money("10.00"))
        #expect(try cap(.weekly, "100.00").isLooser(other))
        let dollars = NativeCommitmentRule.cap(
            category: fixture.shopping.id, period: .weekly, limit: try Money("10.00", currency: .usd))
        #expect(try cap(.weekly, "100.00").isLooser(dollars))
    }

    @Test("A pause waits 48 hours like a raise; a resume applies at once")
    func pause() throws {
        let now = try fixture.berlin(10, 13, 14, 0)
        let effective = now.addingTimeInterval(NativeSpendingCommitment.looseningDelay)
        let rule = NativeCommitmentRule.waitAtOrAbove(try fixture.money("50.00"))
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

    @Test("A wait rule asks for a wait from its exact amount, only in its currency and only while active")
    func requiredWait() throws {
        let now = try fixture.berlin(10, 13, 14, 0)
        let rule = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("50.00")))
        #expect(NativeCommitments.requiredWait(for: try fixture.money("50.00"), commitments: [rule], at: now))
        #expect(!NativeCommitments.requiredWait(for: try fixture.money("49.99"), commitments: [rule], at: now))
        let dollars = try Money("80.00", currency: .usd)
        #expect(!NativeCommitments.requiredWait(for: dollars, commitments: [rule], at: now))
        let paused = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("50.00")), paused: true)
        #expect(!NativeCommitments.requiredWait(for: try fixture.money("80.00"), commitments: [paused], at: now))
    }

    @Test("A monthly cap counts the expenses of its category in the month; spending equal to the cap is not over")
    func monthlyStatus() throws {
        let (book, _) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 1), category: fixture.shopping),
            .init(amount: "25.00", day: fixture.day(10, 31), category: fixture.shopping),
            .init(amount: "99.00", day: fixture.day(9, 30), category: fixture.shopping),
            .init(amount: "40.00", day: fixture.day(10, 2), category: fixture.eatingOut),
        ])
        let status = try NativeCommitments.status(
            fixture.shopping.id, period: .monthly, limit: fixture.money("100.00"), ledger: book,
            today: fixture.day(10, 14))
        #expect(status.period == (try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))))
        #expect(status.spent == (try fixture.money("55.00")))
        #expect(status.over == nil)
        #expect(status.left == (try fixture.money("45.00")))
        let exact = try NativeCommitments.status(
            fixture.shopping.id, period: .monthly, limit: fixture.money("55.00"), ledger: book,
            today: fixture.day(10, 14))
        #expect(exact.over == nil)
        #expect(exact.left == (try fixture.money("0.00")))
    }

    @Test("December ends on the 31st and the next year is outside it; over the cap leaves nothing left")
    func decemberStatus() throws {
        let (book, _) = try fixture.book([
            .init(amount: "60.00", day: fixture.day(12, 31), category: fixture.shopping),
            .init(amount: "5.00", day: FinancialDate(year: 2027, month: 1, day: 1), category: fixture.shopping),
        ])
        let status = try NativeCommitments.status(
            fixture.shopping.id, period: .monthly, limit: fixture.money("50.00"), ledger: book,
            today: fixture.day(12, 15))
        #expect(status.period == (try FinancialDateRange(start: fixture.day(12, 1), end: fixture.day(12, 31))))
        #expect(status.over == (try fixture.money("10.00")))
        #expect(status.left == nil)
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
        let wait = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("50.00")))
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
