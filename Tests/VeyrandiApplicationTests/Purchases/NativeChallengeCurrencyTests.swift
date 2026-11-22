import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// A challenge counts spending in every currency. A sum that lacks a rate is not available: it never reads as
/// On track.
struct NativeChallengeCurrencyTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func noSpend() throws -> NativeSpendingChallenge {
        try NativeSpendingChallenge(
            name: "No eating out", period: .init(start: fixture.day(10, 1), end: fixture.day(10, 31)),
            categories: [fixture.eatingOut.id], allowance: fixture.money("0"))
    }

    @Test func spendingInAnotherCurrencyNeedsARateAndThenCounts() throws {
        let challenge = try noSpend()
        let today = try fixture.day(10, 20)
        let (book, events) = try fixture.book([
            .init(amount: "12.50", day: fixture.day(10, 14), category: fixture.eatingOut, currency: .usd)
        ])
        func status(_ rates: [ExchangeRateBasis]?) throws -> NativeChallengeStatus {
            try NativeChallenges.status(
                challenge, read: fixture.entry.read(book), rates: rates, captures: [], today: today)
        }
        #expect(try status([]) == .unavailable(.missingRate(.init(sources: [.usd], target: .eur, asOf: today))))
        #expect(try status(nil) == .unavailable(.currencySettingsUnavailable))
        // 12.50 USD at 0.92 EUR for each USD is 11.50 EUR.
        let rate = try fixture.rate(.usd, .eur, "0.92", on: today)
        #expect(try status([rate]) == .over(spent: fixture.money("11.50"), records: events))
        let days = try NativeChallenges.days(challenge, ledger: book, captures: [], today: today)
        #expect(days[13].state == .consumed)
        #expect(try NativeChallenges.expenses(challenge, ledger: book, through: today).map(\.event) == events)
    }

    @Test func aDraftInAnotherCurrencyStillWaitsForReview() throws {
        let draft = try NativeWalletCapture(
            amount: Money("9.00", currency: .usd), merchant: "Cafe Lumen", card: "",
            capturedAt: fixture.berlin(10, 14, 12, 0), timeZoneIdentifier: "Europe/Berlin")
        let (empty, _) = try fixture.book([])
        let status = try NativeChallenges.status(
            try noSpend(), read: fixture.entry.read(empty), rates: [], captures: [draft], today: fixture.day(10, 20))
        #expect(status == .unknown(drafts: 1, left: try fixture.money("0")))
    }

    @Test("The summary excludes future records and drafts on consumed days")
    func summaryMatchesDayStates() throws {
        let cutoff = try fixture.day(10, 14)
        let challenge = try NativeSpendingChallenge(
            name: "Eating out", period: .init(start: fixture.day(10, 1), end: fixture.day(10, 31)),
            categories: [fixture.eatingOut.id], allowance: fixture.money("50"))
        let (book, events) = try fixture.book([
            .init(amount: "12.50", day: cutoff, category: fixture.eatingOut),
            .init(amount: "75", day: fixture.day(10, 15), category: fixture.eatingOut),
        ])
        let captures = try [14, 15].map { day in
            try NativeWalletCapture(
                amount: fixture.money("8"), merchant: "Cafe", card: "",
                capturedAt: fixture.berlin(10, day, 12, 0), timeZoneIdentifier: "Europe/Berlin")
        }
        let read = try fixture.entry.read(book)
        let status = try NativeChallenges.status(challenge, read: read, rates: [], captures: captures, today: cutoff)
        #expect(status == .onTrack(left: try fixture.money("37.50")))
        let days = try NativeChallenges.days(challenge, ledger: book, captures: captures, today: cutoff)
        #expect(days[13].state == .consumed && days[14].state == .upcoming)
        #expect(try NativeChallenges.expenses(challenge, ledger: book, through: cutoff).map(\.event) == [events[0]])
    }

    @Test func aRefundWithNoExpenseLeavesTheWholeAllowance() throws {
        let challenge = try NativeSpendingChallenge(
            name: "Eating out", period: .init(start: fixture.day(10, 1), end: fixture.day(10, 31)),
            categories: [fixture.eatingOut.id], allowance: fixture.money("50.00"))
        let refund = try fixture.event(
            .init(amount: "15.00", day: fixture.day(10, 14), category: fixture.eatingOut, purpose: .refund))
        let (book, _) = try fixture.book([], extra: [refund])
        let status = try NativeChallenges.status(
            challenge, read: fixture.entry.read(book), rates: [], captures: [], today: fixture.day(10, 20))
        #expect(status == .onTrack(left: try fixture.money("50.00")))
    }
}
