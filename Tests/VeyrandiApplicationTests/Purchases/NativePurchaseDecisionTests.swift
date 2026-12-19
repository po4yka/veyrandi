import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase decisions")
struct NativePurchaseDecisionTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    @Test("Wait tiers by price, and a commitment that asks for a wait at a lower price")
    func tiers() throws {
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("24.99"))) == 0)
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("25.00"))) == 1)
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("99.99"))) == 1)
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("240.00"))) == 7)
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("500.00"))) == 30)
        let now = try fixture.berlin(10, 13, 14, 0)
        let rule = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("20.00"), days: 1))
        let (book, _) = try fixture.book([])
        let rates = try NativeRatesToday(
            read: fixture.entry.read(book), rates: [], today: fixture.day(10, 13), reportingCurrency: .eur)
        let days = try NativeCommitments.waitDays(
            for: fixture.money("22.00"), commitments: [rule], rates: rates, at: now)
        #expect(days == .value(1))
    }

    @Test("Edited tiers of a space set the wait by price; a commitment can only make the wait longer")
    func editedTiers() throws {
        let tiers = try NativeWaitTiers(rows: [
            .init(from: ExactDecimal("50"), days: 2), .init(from: ExactDecimal("1000"), days: 14),
        ])
        #expect(tiers.rows.map(\.days) == [2, 14])
        #expect(try tiers.days(for: ExactRational(ExactDecimal("49.99"))) == 0)
        #expect(try tiers.days(for: ExactRational(ExactDecimal("240.00"))) == 2)
        #expect(try tiers.days(for: ExactRational(ExactDecimal("1000.00"))) == 14)
        #expect(throws: DomainValidationError.self) {
            try NativeWaitTiers(
                rows: [.init(from: ExactDecimal("50"), days: 2), .init(from: ExactDecimal("50"), days: 3)])
        }
        #expect(throws: DomainValidationError.self) { try NativeWaitTiers(rows: [.init(from: .zero, days: 1)]) }
        #expect(throws: DomainValidationError.self) {
            try NativeWaitTiers(
                rows: [.init(from: ExactDecimal("100"), days: 7), .init(from: ExactDecimal("500"), days: 1)])
        }
        let (ledger, _) = try fixture.book([])
        let rates = try NativeRatesToday(
            read: fixture.entry.read(ledger), rates: [], today: fixture.day(10, 13), reportingCurrency: .eur)
        let now = try fixture.berlin(10, 13, 14, 0)
        let price = try fixture.money("240.00")
        #expect(
            try NativeCommitments.waitDays(for: price, commitments: [], tiers: tiers, rates: rates, at: now)
                == .value(2))
        let rule = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("200.00"), days: 5))
        #expect(
            try NativeCommitments.waitDays(for: price, commitments: [rule], tiers: tiers, rates: rates, at: now)
                == .value(5))
        let shorter = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("200.00"), days: 1))
        #expect(
            try NativeCommitments.waitDays(for: price, commitments: [shorter], tiers: tiers, rates: rates, at: now)
                == .value(2))
    }

    @Test("The Planning block lists the waits without a decision, the earliest end first")
    func openWaits() throws {
        func wait(_ name: String, days: Int) throws -> NativePurchaseWait {
            try NativePurchaseWait(
                name: name, price: fixture.money("240.00"), startedAt: fixture.berlin(10, 22, 19, 30), tierDays: days,
                timeZoneIdentifier: "Europe/Berlin")
        }
        let late = try wait("Desk", days: 30), soon = try wait("Lamp", days: 1)
        var decided = try wait("Chair", days: 7)
        try decided.decide(.skipped, desire: nil, at: try fixture.berlin(10, 23, 9, 0))
        #expect(NativeWaitDecisions.open([late, decided, soon]).map(\.name) == ["Lamp", "Desk"])
    }

    @Test("A 7-day wait keeps its local end across the clock change; an early decision is recorded")
    func waitAcrossClockChange() throws {
        let start = try fixture.berlin(10, 22, 19, 30)
        var wait = try NativePurchaseWait(
            name: "Headphones", price: fixture.money("240.00"), startedAt: start,
            tierDays: NativeWaitTiers.days(for: ExactRational(ExactDecimal("240.00"))),
            timeZoneIdentifier: "Europe/Berlin", desireAtStart: 4)
        #expect(wait.endsAt == (try fixture.berlin(10, 29, 19, 30)))
        #expect(wait.endsAt.timeIntervalSince(start) == 7 * 86_400 + 3_600)
        wait.price = try fixture.money("80.00")
        #expect(wait.endsAt == (try fixture.berlin(10, 29, 19, 30)))
        #expect(wait.status(at: try fixture.berlin(10, 26, 9, 0)) == .waiting)
        #expect(wait.status(at: try fixture.berlin(10, 29, 19, 30)) == .readyToDecide)
        try wait.decide(.skipped, desire: 2, at: try fixture.berlin(10, 26, 9, 0))
        #expect(wait.decidedEarly)
        #expect(wait.desireAtStart == 4 && wait.desireAtDecision == 2)
        #expect(try NativeWaitDecisions.notSpent([wait]) == [try fixture.money("80.00")])
        try wait.decide(.bought(event: nil), desire: nil, at: try fixture.berlin(10, 30, 9, 0))
        #expect(try NativeWaitDecisions.notSpent([wait]).isEmpty)
        #expect(throws: DomainValidationError.self) { try wait.decide(.skipped, desire: nil, at: Date()) }
    }

    @Test("Buy candidates: on or after the start, within 10 percent, the same category; variance after confirmation")
    func candidates() throws {
        let (book, events) = try fixture.book([
            .init(amount: "228.00", day: fixture.day(10, 30), category: fixture.shopping),
            .init(amount: "270.00", day: fixture.day(10, 30), category: fixture.shopping),
            .init(amount: "235.00", day: fixture.day(10, 20), category: fixture.shopping),
            .init(amount: "240.00", day: fixture.day(10, 30), category: fixture.eatingOut),
        ])
        let wait = try NativePurchaseWait(
            name: "Headphones", price: fixture.money("240.00"), category: fixture.shopping.id,
            startedAt: fixture.berlin(10, 22, 19, 30), tierDays: 7, timeZoneIdentifier: "Europe/Berlin")
        let found = try NativeWaitDecisions.candidates(for: wait, ledger: book, taken: [])
        #expect(found.map(\.event) == [events[0]])
        #expect(try NativeWaitDecisions.variance(wait, actual: found[0].amount) == fixture.money("-12.00"))
        #expect(try NativeWaitDecisions.candidates(for: wait, ledger: book, taken: [events[0]]).isEmpty)
    }

    @Test("Linked records review at any amount; selected categories from 50.00; a return reminder two days before")
    func reviews() throws {
        let (book, events) = try fixture.book([
            .init(amount: "30.00", day: fixture.day(10, 10), category: fixture.eatingOut),
            .init(amount: "49.99", day: fixture.day(10, 10), category: fixture.shopping),
            .init(amount: "50.00", day: fixture.day(10, 10), category: fixture.shopping),
            .init(amount: "120.00", day: fixture.day(10, 10), category: fixture.eatingOut),
        ])
        var wait = try NativePurchaseWait(
            name: "Dinner", price: fixture.money("30.00"), startedAt: fixture.berlin(10, 1, 9, 0), tierDays: 1,
            timeZoneIdentifier: "Europe/Berlin")
        try wait.decide(.bought(event: events[0]), desire: nil, at: fixture.berlin(10, 10, 9, 0))
        var purchases = NativePurchaseBook(
            waits: [wait], settings: .init(reviewCategories: [fixture.shopping.id]))
        let eligible = try NativePurchaseReviews.eligible(
            ledger: book, book: purchases, reportingCurrency: .eur, rates: [], today: fixture.day(10, 24))
        #expect(Set(eligible.map(\.event)) == [events[0], events[2]])
        #expect(eligible.first?.reviewOn == (try fixture.day(10, 24)))
        func due(_ day: Int) throws -> Int {
            try NativePurchaseReviews.due(
                ledger: book, book: purchases, reportingCurrency: .eur, rates: [], today: fixture.day(10, day)
            ).count
        }
        #expect(try due(23) == 0)
        #expect(try due(24) == 2)
        let later = try NativePurchaseReviews.upcoming(
            ledger: book, book: purchases, reportingCurrency: .eur, rates: [], today: fixture.day(10, 23))
        #expect(later.map(\.reviewOn) == [try fixture.day(10, 24), try fixture.day(10, 24)])
        #expect(
            try NativePurchaseReviews.upcoming(
                ledger: book, book: purchases, reportingCurrency: .eur, rates: [], today: fixture.day(10, 24)
            ).isEmpty)
        let event = try #require(book.events.first { $0.id == events[2] })
        #expect(throws: DomainValidationError.self) {
            try NativePurchaseReviews.setReturnBy(try fixture.day(10, 9), for: event, in: &purchases)
        }
        try NativePurchaseReviews.setReturnBy(try fixture.day(10, 24), for: event, in: &purchases)
        let today = try fixture.day(10, 20)
        let reminders = try NativePurchaseReviews.returnReminders(ledger: book, book: purchases, today: today)
        #expect(reminders.map(\.remindOn) == [try fixture.day(10, 22)])
        var review = purchases.review(for: events[2])
        review.answer = .worthIt
        review.refunded = true
        purchases.update(review)
        #expect(try NativePurchaseReviews.returnReminders(ledger: book, book: purchases, today: today).isEmpty)
        #expect(purchases.review(for: events[2]).answer == .worthIt)
    }

    @Test("Patterns need five answers for a rate; small purchases are a count and a total")
    func patterns() throws {
        let late = try (1...6).map { index in
            NativePurchaseFixture.Row(
                amount: "20.00", day: try fixture.day(10, index), category: fixture.eatingOut, hour: 23)
        }
        let small = try ["2.50", "3.00", "9.99", "10.00"].map {
            NativePurchaseFixture.Row(amount: $0, day: try fixture.day(10, 20))
        }
        let (book, events) = try fixture.book(late + small)
        var purchases = NativePurchaseBook()
        for (index, event) in events.prefix(6).enumerated() {
            purchases.update(.init(event: event, answer: index < 4 ? .notWorthIt : .worthIt))
        }
        let groups = NativePurchasePatterns.groups(ledger: book, book: purchases)
        let night = try #require(groups.first { $0.key == .timeBand(3) })
        #expect(night.answered == 6 && night.notWorthIt == 4 && night.percent == 67)
        purchases.reviews.removeAll { $0.event == events[0] || $0.event == events[1] }
        let remaining = NativePurchasePatterns.groups(ledger: book, book: purchases)
        let fewer = try #require(remaining.first { $0.key == .timeBand(3) })
        #expect(fewer.answered == 4 && fewer.percent == nil)
        let threshold = try fixture.money("10.00")
        let line = try NativePurchasePatterns.small(ledger: book, threshold: threshold, today: fixture.day(10, 31))
        let expected = try fixture.money("15.49")
        #expect(line.count == 3)
        #expect(line.total == expected)
    }

    @Test("A raised cap waits 48 hours and can be cancelled; a lower cap applies at once; over by the actual amount")
    func commitments() throws {
        let raisedAt = try fixture.berlin(10, 13, 14, 0)
        let shopping = fixture.shopping.id
        let cap = NativeCommitmentRule.cap(category: shopping, period: .weekly, limit: try fixture.money("100.00"))
        var commitment = NativeSpendingCommitment(rule: cap)
        let raised = NativeCommitmentRule.cap(category: shopping, period: .weekly, limit: try fixture.money("150.00"))
        commitment.change(to: raised, paused: false, at: raisedAt)
        #expect(commitment.effectiveRule(at: try fixture.berlin(10, 15, 13, 59)) == cap)
        #expect(commitment.effectiveRule(at: try fixture.berlin(10, 15, 14, 0)) == raised)
        var cancelled = commitment
        cancelled.cancelPending()
        #expect(cancelled.effectiveRule(at: try fixture.berlin(10, 16, 0, 0)) == cap)
        let lower = NativeCommitmentRule.cap(category: shopping, period: .weekly, limit: try fixture.money("80.00"))
        commitment.change(to: lower, paused: false, at: raisedAt)
        #expect(commitment.effectiveRule(at: raisedAt) == lower)
        commitment.change(to: nil, paused: false, at: raisedAt)
        #expect(commitment.effectiveRule(at: try fixture.berlin(10, 15, 13, 0)) == lower)
        #expect(commitment.effectiveRule(at: try fixture.berlin(10, 15, 14, 0)) == nil)
        let (book, _) = try fixture.book([
            .init(amount: "92.00", day: fixture.day(10, 12), category: fixture.shopping),
            .init(amount: "15.00", day: fixture.day(10, 14), category: fixture.shopping),
            .init(amount: "40.00", day: fixture.day(10, 11), category: fixture.shopping),
        ])
        let status = try NativeCommitments.status(
            fixture.shopping.id, period: .weekly, limit: fixture.money("100.00"), read: fixture.entry.read(book),
            rates: [], today: fixture.day(10, 14))
        #expect(status.period.start == (try fixture.day(10, 12)))
        #expect(status.over == (try fixture.money("7.00")))
    }

    @Test("Challenge status: Over with its records, then Unknown with a draft, then On track with what is left")
    func challenges() throws {
        let october = try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))
        let noSpend = try NativeSpendingChallenge(
            name: "No eating out", period: october, categories: [fixture.eatingOut.id], allowance: fixture.money("0"))
        let draft = try NativeWalletCapture(
            amount: fixture.money("9.00"), merchant: "Cafe Lumen", card: "", capturedAt: fixture.berlin(10, 14, 12, 0),
            timeZoneIdentifier: "Europe/Berlin")
        let (empty, _) = try fixture.book([])
        #expect(
            try NativeChallenges.status(
                noSpend, read: fixture.entry.read(empty), rates: [], captures: [draft], today: fixture.day(10, 20))
                == .unknown(drafts: 1, left: fixture.money("0")))
        let (spent, events) = try fixture.book([
            .init(amount: "12.50", day: fixture.day(10, 14), category: fixture.eatingOut)
        ])
        #expect(
            try NativeChallenges.status(
                noSpend, read: fixture.entry.read(spent), rates: [], captures: [draft], today: fixture.day(10, 20))
                == .over(spent: fixture.money("12.50"), records: events))
        let capped = try NativeSpendingChallenge(
            name: "Cafe cap", period: october, categories: [fixture.eatingOut.id], allowance: fixture.money("50.00"))
        let (some, _) = try fixture.book([.init(amount: "32.00", day: fixture.day(10, 3), category: fixture.eatingOut)])
        #expect(
            try NativeChallenges.status(
                capped, read: fixture.entry.read(some), rates: [], captures: [], today: fixture.day(10, 20))
                == .onTrack(left: fixture.money("18.00")))
        let days = try NativeChallenges.days(capped, ledger: some, captures: [], today: fixture.day(10, 4))
        #expect(days.prefix(5).map(\.state) == [.avoided, .avoided, .consumed, .avoided, .upcoming])
    }

    @Test("A challenge counts only the split of a receipt that is in its category")
    func challengeCountsTheSplitInScope() throws {
        let october = try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))
        let capped = try NativeSpendingChallenge(
            name: "Cafe cap", period: october, categories: [fixture.eatingOut.id], allowance: fixture.money("50.00"))
        let receipt = try fixture.splitExpense(
            "80.00", of: fixture.shopping, "20.00", of: fixture.eatingOut, day: fixture.day(10, 3))
        let (book, _) = try fixture.book([], extra: [receipt])
        #expect(
            try NativeChallenges.status(
                capped, read: fixture.entry.read(book), rates: [], captures: [], today: fixture.day(10, 20))
                == .onTrack(left: fixture.money("30.00")))
    }

    @Test("A repeated Wallet event is one draft; a confirmed draft becomes one expense")
    func wallet() throws {
        let entry = NativeWalletInboxEntry(
            amount: "42.80", currency: "EUR", merchant: "Cafe Lumen", card: "Source",
            capturedAt: try fixture.berlin(10, 14, 12, 0), timeZoneIdentifier: "Europe/Berlin")
        var purchases = NativePurchaseBook()
        #expect(NativeWalletInbox.merge([entry, entry], into: &purchases) == 1)
        #expect(NativeWalletInbox.merge([entry], into: &purchases) == 0)
        let capture = try #require(purchases.captures.first)
        let (book, _) = try fixture.book([])
        let unit = try #require(NativeWalletConfirmation.suggestedUnit(for: capture, book: book))
        #expect(unit.id == fixture.entry.sourceUnit.id)
        let prepared = try NativeWalletConfirmation.prepare(
            capture, unit: .init(spaceID: fixture.space, id: unit.id),
            category: .init(spaceID: fixture.space, id: fixture.eatingOut.id), read: fixture.entry.read(book),
            stamp: (fixture.entry.device, fixture.entry.instant))
        let after = try book.applying(prepared.command, at: fixture.entry.instant).book
        let added = try #require(after.events.first)
        #expect(added.components.first?.amount == (try fixture.money("42.80")))
        #expect(added.dates.financialDate == (try fixture.day(10, 14)))
        #expect(added.content.annotations.note == "Cafe Lumen")
        #expect(NativeWalletConfirmation.recorded(capture, in: book) == nil)
        #expect(NativeWalletConfirmation.recorded(capture, in: after) == added.id)
        #expect(throws: DomainValidationError.conflict) {
            try NativeWalletConfirmation.prepare(
                capture, unit: .init(spaceID: fixture.space, id: unit.id), category: nil,
                read: fixture.entry.read(after), stamp: (fixture.entry.device, fixture.entry.instant))
        }
    }
}
