import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Purchase tools in life time: a comparison block keeps money when its over state differs")
struct NativePurchaseLifeTimeTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func hours(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    private func flat() throws -> NativeLifeTime {
        try #require(NativeLifeTime(settings: .init(payPerHour: fixture.money("20")), jobs: [], rates: nil))
    }

    private func raised() throws -> NativeLifeTime {
        func pay(_ rate: String) throws -> PayDefinition {
            try PayDefinition(basis: .hourly(fixture.money(rate)), adjustments: PayAdjustments())
        }
        let job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try fixture.day(1, 1), definition: try pay("10")),
                NativeJobTerms(starts: try fixture.day(10, 10), definition: try pay("40")),
            ], createdAt: Date(timeIntervalSince1970: 1_780_000_000))
        return try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
    }

    private func cap(_ book: LedgerBook, limit: String) throws -> NativeCapStatus {
        try NativeCommitments.status(
            fixture.shopping.id, period: .monthly, limit: fixture.money(limit), read: fixture.entry.read(book),
            rates: [], today: fixture.day(10, 14))
    }

    private func challenge(_ allowance: String) throws -> NativeSpendingChallenge {
        try NativeSpendingChallenge(
            name: "Cafe cap", period: FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31)),
            categories: [fixture.eatingOut.id], allowance: fixture.money(allowance))
    }

    @Test("A cap nets a refund in time: 45 of 50 at 20 an hour leaves a quarter of an hour")
    func capInTime() throws {
        let (book, _) = try fixture.book([
            .init(amount: "60.00", day: fixture.day(10, 5), category: fixture.shopping),
            .init(amount: "15.00", day: fixture.day(10, 9), category: fixture.shopping, purpose: .refund),
        ])
        let time = try #require(try cap(book, limit: "50.00").time(in: flat(), today: fixture.day(10, 14)))
        #expect(time.over == nil && time.forecastOver == nil)
        #expect(try time.left?.compared(to: hours("0.25")) == .orderedSame)
    }

    @Test("A raise after the purchase makes the cap over in time but not in money, so the block keeps money")
    func capKeepsMoneyWhenTheStatesDiffer() throws {
        let (book, _) = try fixture.book([.init(amount: "45.00", day: fixture.day(10, 5), category: fixture.shopping)])
        let status = try cap(book, limit: "50.00")
        #expect(status.over == nil)
        #expect(status.time(in: try raised(), today: try fixture.day(10, 14)) == nil)
        #expect(status.time(in: try flat(), today: try fixture.day(10, 14))?.left != nil)
    }

    @Test("A challenge gives spent and left in time only for the money state it is asked about")
    func challengeInTime() throws {
        let (book, _) = try fixture.book([.init(amount: "32.00", day: fixture.day(10, 3), category: fixture.eatingOut)])
        let capped = try challenge("50.00")
        let today = try fixture.day(10, 20)
        let time = try #require(
            NativeChallenges.time(capped, ledger: book, today: today, over: false, in: try flat()))
        #expect(try time.spent.compared(to: hours("1.6")) == .orderedSame)
        #expect(try time.left.compared(to: hours("0.9")) == .orderedSame)
        #expect(NativeChallenges.time(capped, ledger: book, today: today, over: true, in: try flat()) == nil)
        #expect(NativeChallenges.time(capped, ledger: book, today: today, over: false, in: try raised()) == nil)
    }

    @Test("Small purchases give one dated part for each counted record")
    func smallPurchaseParts() throws {
        let (book, _) = try fixture.book([
            .init(amount: "4.00", day: fixture.day(10, 2), category: fixture.eatingOut),
            .init(amount: "6.00", day: fixture.day(10, 9), category: fixture.shopping),
            .init(amount: "30.00", day: fixture.day(10, 3), category: fixture.shopping),
        ])
        let line = try NativePurchasePatterns.small(
            ledger: book, threshold: fixture.money("10.00"), today: fixture.day(10, 31))
        #expect(Set(line.parts.map(\.date)) == [try fixture.day(10, 2), try fixture.day(10, 9)])
        let spent = try #require(try flat().flow(line.parts).expense)
        #expect(try spent.compared(to: hours("0.5")) == .orderedSame)
    }
}
