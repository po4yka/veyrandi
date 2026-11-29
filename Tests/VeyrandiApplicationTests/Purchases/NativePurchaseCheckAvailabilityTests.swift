import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePurchaseCheckAvailabilityTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func challenge() throws -> NativeSpendingChallenge {
        try NativeSpendingChallenge(
            name: "No eating out", period: .init(start: fixture.day(10, 1), end: fixture.day(10, 31)),
            categories: [fixture.eatingOut.id], allowance: fixture.money("20"))
    }

    @Test func aChallengeAnswersFromTheLedgerAndNeedsValidRates() throws {
        let today = try fixture.day(10, 20)
        let (book, events) = try fixture.book([
            .init(amount: "12.50", day: fixture.day(10, 14), category: fixture.eatingOut)
        ])
        let read = try fixture.entry.read(book)
        let challenge = try challenge()
        let expenses = NativeChallenges.expensesIfAvailable(challenge, ledger: book, through: today)
        #expect(expenses.map(\.event) == events)
        let days = try #require(NativeChallenges.daysIfAvailable(challenge, ledger: book, captures: [], today: today))
        #expect(
            days.map(\.state)
                == (try NativeChallenges.days(challenge, ledger: book, captures: [], today: today)).map(\.state))
        let status = NativeChallenges.statusIfAvailable(
            challenge, read: read, rates: [], captures: [], today: today)
        #expect(status == .onTrack(left: try fixture.money("7.50")))
        let rate = try fixture.rate(.usd, .eur, "0.92", on: today)
        #expect(
            NativeChallenges.statusIfAvailable(challenge, read: read, rates: [rate, rate], captures: [], today: today)
                == nil)
    }

    @Test func aPurchaseCheckAnswersAndNeedsValidRates() throws {
        let today = try fixture.day(10, 31)
        let (book, ids) = try fixture.book([
            .init(amount: "40.00", day: fixture.day(10, 10), category: fixture.shopping)
        ])
        let read = try fixture.entry.read(book)
        let input = NativePurchaseCheckInput(price: try fixture.money("100.00"), category: fixture.shopping.id)
        let now = Date()
        let context = NativePurchaseCheckContext(
            read: read, rates: [], book: NativePurchaseBook(), today: today, now: now)
        let check = try #require(NativePurchaseChecks.evaluateIfAvailable(input, context: context))
        #expect(check.similar == .value(.init(count: 1, total: .value(try fixture.money("40.00")))))
        #expect(NativePurchaseChecks.similarRecordsIfAvailable(input, ledger: book, today: today) == ids)
        let rate = try fixture.rate(.usd, .eur, "0.92", on: today)
        let broken = NativePurchaseCheckContext(
            read: read, rates: [rate, rate], book: NativePurchaseBook(), today: today, now: now)
        #expect(NativePurchaseChecks.evaluateIfAvailable(input, context: broken) == nil)
    }

    @Test func theEnvelopeAndAllowanceLinesAnswerForABudget() throws {
        let budget = try NativeBudgetPaceFixture()
        let shopping = try budget.category("Shopping")
        let day = try budget.day(9, 20)
        let plan = try budget.plan(limit: "50", rules: [BudgetSelection(categories: [shopping.reference])])
        let read = try budget.read(plan, [], categories: [shopping.record])
        let draft = NativePurchaseCheckInput(price: try fixture.money("10.00"), category: shopping.record.id)
        let rates = try #require(
            NativeRatesToday.forPurchaseIfAvailable(
                price: draft.price, read: read, rates: [], reportingCurrency: .eur, today: day))
        let envelope = try #require(
            NativePurchaseChecks.envelopeLineIfAvailable(draft, read: read, rates: rates, today: day))
        #expect(envelope == (try NativePurchaseChecks.envelopeLine(draft, read: read, rates: rates, today: day)))
        let allowance = try #require(NativePurchaseChecks.allowanceLineIfAvailable(envelope, today: day))
        #expect(allowance == (try NativePurchaseChecks.allowanceLine(envelope, today: day)))
        let rate = try fixture.rate(.usd, .eur, "0.92", on: day)
        #expect(
            NativeRatesToday.forPurchaseIfAvailable(
                price: draft.price, read: read, rates: [rate, rate], reportingCurrency: nil, today: day) == nil)
    }

    @Test func smallPurchasesAndRefundsAnswerFromTheLedger() throws {
        let (book, events) = try fixture.book([.init(amount: "30.00", day: fixture.day(10, 1))])
        let expense = try #require(book.events.first { $0.id == events[0] })
        let read = try fixture.entry.read(book)
        let stamp = (fixture.entry.device, fixture.entry.instant)
        let refund = try NativePurchaseRefund.prepare(
            of: expense, amount: fixture.money("20.00"), on: fixture.day(10, 2), read: read, stamp: stamp)
        let after = try book.applying(refund, at: fixture.entry.instant).book
        guard case .event(let record)? = refund.operations.first else {
            Issue.record("No refund event")
            return
        }
        let left = NativePurchaseRefund.remainingIfAvailable(of: expense, earlier: [record.id], in: after)
        #expect(left == (try fixture.money("10.00")))
        let over = NativePurchaseRefund.overRefundIfAvailable(of: expense, earlier: [record.id], in: after)
        #expect(over == (try NativePurchaseRefund.overRefund(of: expense, earlier: [record.id], in: after)))
        let small = try #require(
            NativePurchasePatterns.smallIfAvailable(
                ledger: book, threshold: fixture.money("40.00"), today: fixture.day(10, 31)))
        #expect(small.count == 1)
    }
}
