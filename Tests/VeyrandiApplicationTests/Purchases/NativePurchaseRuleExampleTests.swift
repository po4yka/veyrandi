import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase rules: the worked examples of the calculation rules")
struct NativePurchaseRuleExampleTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func wait(_ price: String, name: String = "Headphones", currency: Currency = .eur) throws
        -> NativePurchaseWait
    {
        try NativePurchaseWait(
            name: name, price: Money(price, currency: currency), category: fixture.shopping.id,
            startedAt: fixture.berlin(10, 22, 19, 30), tierDays: 7, timeZoneIdentifier: "Europe/Berlin")
    }

    @Test("Rule 1: 620.00 over 10 days is 62.00 → 53.00 a day after 90.00; 60.00 gives 0.00 a day, short by 30.00")
    func allowance() throws {
        let period = try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))
        func line(left: String) throws -> NativeCheckLine<NativeAllowanceAfter> {
            let remaining = try fixture.money(left)
            let after = try remaining.subtracting(fixture.money("90.00"))
            let envelope = NativeEnvelope(
                name: "Household", period: period, remaining: remaining,
                exactRemaining: MoneyCalculations.quantity(remaining))
            return try NativePurchaseChecks.allowanceLine(
                .value(.init(envelope: envelope, after: after, exactAfter: MoneyCalculations.quantity(after))),
                today: fixture.day(10, 22))
        }
        #expect(
            try line(left: "620.00")
                == .value(.init(days: 10, before: try fixture.money("62.00"), perDay: try fixture.money("53.00"))))
        #expect(
            try line(left: "60.00")
                == .value(
                    .init(
                        days: 10, before: try fixture.money("6.00"), perDay: try fixture.money("0.00"),
                        shortBy: try fixture.money("30.00"))))
    }

    @Test("A remainder of −0.004 shows as 0.00 but is over the budget, not a fit")
    func overByLessThanACent() throws {
        let period = try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))
        let remaining = try fixture.money("10.00")
        let envelope = NativeEnvelope(
            name: "Household", period: period, remaining: remaining,
            exactRemaining: MoneyCalculations.quantity(remaining))
        let zero = MoneyCalculations.quantity(try fixture.money("0.00"))
        let exact = try zero.subtracting(
            ExactQuantity(value: ExactRational(try ExactDecimal("0.004")), unit: zero.unit))
        let after = NativeEnvelopeAfter(
            envelope: envelope, after: try fixture.money("0.00"), exactAfter: exact, isEstimated: true)
        #expect(after.isOver)
    }

    @Test("Rule 1: 100.00 ÷ 18.00 is 5.555…, shown as 5.6 hours; a zero or negative basis is not 0 hours")
    func workHours() throws {
        let (book, _) = try fixture.book([])
        let rates = try NativeRatesToday(
            read: fixture.entry.read(book), rates: [], today: fixture.day(10, 22), reportingCurrency: .eur)
        let basis = try fixture.money("18.00")
        #expect(
            try NativePurchaseChecks.hours(fixture.money("100.00"), basis: basis, rates: rates)
                == .value(try ExactRational(canonicalNumerator: "50", canonicalDenominator: "9")))
        #expect(
            try NativePurchaseChecks.hours(fixture.money("90.00"), basis: basis, rates: rates)
                == .value(ExactRational(try ExactDecimal("5"))))
        #expect(
            try NativePurchaseChecks.hours(fixture.money("90.00"), basis: fixture.money("0"), rates: rates)
                == .unavailable(.setPayBasis))
    }

    @Test("Rule 1: the one rate to add also comes from the goal line and the saving time")
    func goalRate() throws {
        let rate = NativeMissingRate(sources: [.usd], target: .eur, asOf: try fixture.day(10, 22))
        var check = NativePurchaseCheck(
            price: try fixture.money("90.00"), envelope: .unavailable(.noBudget), allowance: .unavailable(.noBudget),
            workHours: .unavailable(.setPayBasis), goalDelay: .unavailable(.missingRate(rate)),
            similar: .unavailable(.chooseCategory), yearlyCost: nil, parts: nil,
            wait: .value(.init(days: 1, threshold: nil)))
        #expect(check.missingRate(includingTotal: true) == rate)
        check = NativePurchaseCheck(
            price: check.price, envelope: check.envelope, allowance: check.allowance, workHours: check.workHours,
            goalDelay: .unavailable(.noGoal), similar: check.similar, yearlyCost: nil, parts: nil, wait: check.wait,
            savingTime: .unavailable(.missingRate(rate)))
        #expect(check.missingRate(includingTotal: true) == rate)
    }

    @Test("Rule 2: 100.00 and 499.99 get 7 days; a 7-day wait extended by 7 days ends Thu 5 Nov at 19:30")
    func tiersAndExtension() throws {
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("99.99"))) == 1)
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("100.00"))) == 7)
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("499.99"))) == 7)
        #expect(try NativeWaitTiers.days(for: ExactRational(ExactDecimal("500.00"))) == 30)
        var wait = try wait("240.00")
        #expect(wait.endsAt == (try fixture.berlin(10, 29, 19, 30)))
        try wait.extend(days: 7)
        #expect(wait.endsAt == (try fixture.berlin(11, 5, 19, 30)))
        wait.price = try fixture.money("600.00")
        #expect(wait.endsAt == (try fixture.berlin(11, 5, 19, 30)))
    }

    @Test("Rule 3: the range 216.00 to 264.00 includes both ends; another currency and an earlier day are no match")
    func candidateRange() throws {
        let (book, events) = try fixture.book([
            .init(amount: "216.00", day: fixture.day(10, 30), category: fixture.shopping),
            .init(amount: "264.00", day: fixture.day(10, 30), category: fixture.shopping),
            .init(amount: "215.99", day: fixture.day(10, 30), category: fixture.shopping),
            .init(amount: "264.01", day: fixture.day(10, 30), category: fixture.shopping),
            .init(amount: "228.00", day: fixture.day(10, 21), category: fixture.shopping),
            .init(amount: "228.00", day: fixture.day(10, 30), category: fixture.shopping, currency: .usd),
        ])
        var wait = try wait("240.00")
        let found = try NativeWaitDecisions.candidates(for: wait, ledger: book, taken: [])
        #expect(Set(found.map(\.event)) == [events[0], events[1]])
        wait.rejected = [events[0]]
        #expect(try NativeWaitDecisions.candidates(for: wait, ledger: book, taken: []).map(\.event) == [events[1]])
    }

    @Test("Rule 3: skips of 240.00 and 35.00 are Not spent 275.00; a later Bought link of 235.00 leaves 35.00")
    func notSpent() throws {
        let decided = try fixture.berlin(10, 26, 12, 0)
        var first = try wait("240.00")
        try first.decide(.skipped, desire: nil, at: decided)
        var second = try wait("35.00", name: "Book")
        try second.decide(.skipped, desire: nil, at: decided)
        var dollars = try wait("20.00", name: "Cable", currency: .usd)
        try dollars.decide(.skipped, desire: nil, at: decided)
        #expect(try NativeWaitDecisions.notSpent([first, second]) == [try fixture.money("275.00")])
        #expect(
            try NativeWaitDecisions.notSpent([first, second, dollars])
                == [try fixture.money("275.00"), try Money("20.00", currency: .usd)])
        try first.decide(.bought(event: EntityID()), desire: nil, at: fixture.berlin(11, 2, 12, 0))
        #expect(try NativeWaitDecisions.notSpent([first, second]) == [try fixture.money("35.00")])
        #expect(try NativeWaitDecisions.variance(first, actual: fixture.money("235.00")) == fixture.money("-5.00"))
    }

    @Test("Rule 4: a refund from the record page marks the review; a reminder whose time passed says so")
    func refundAndPastReminder() throws {
        let purchase = try fixture.event(.init(amount: "120.00", day: fixture.day(10, 10), category: fixture.shopping))
        let (book, _) = try fixture.book([], extra: [purchase])
        let review = NativePurchaseReview(event: purchase.id, answer: .worthIt, returnBy: try fixture.day(10, 24))
        #expect(!NativePurchaseReviews.isRefunded(review, ledger: book))
        var marked = review
        marked.refunded = true
        #expect(NativePurchaseReviews.isRefunded(marked, ledger: book))
        #expect(marked.answer == .worthIt)
        let plain = try fixture.event(
            .init(amount: "120.00", day: fixture.day(10, 20), category: fixture.shopping, purpose: .refund))
        let refund = try LedgerEvent(
            id: plain.id, metadata: plain.metadata, dates: plain.dates,
            content: .init(
                components: plain.components, movements: plain.movements,
                classifications: plain.content.classifications,
                annotations: .init(settles: .init(spaceID: fixture.space, id: purchase.id))))
        let (refunded, _) = try fixture.book([], extra: [purchase, refund])
        #expect(NativePurchaseReviews.isRefunded(review, ledger: refunded))
        var withWindow = NativePurchaseBook()
        withWindow.update(review)
        #expect(
            try NativePurchaseReviews.returnReminders(ledger: refunded, book: withWindow, today: fixture.day(10, 21))
                .isEmpty)

        var purchases = NativePurchaseBook()
        purchases.update(review)
        let reminder = try #require(
            try NativePurchaseReviews.returnReminders(ledger: book, book: purchases, today: fixture.day(10, 22)).first)
        #expect(reminder.remindOn == (try fixture.day(10, 22)))
        let passed = NativePurchaseReviews.reminderPassed
        #expect(!passed(reminder, try fixture.day(10, 21), 23))
        #expect(!passed(reminder, try fixture.day(10, 22), 8))
        #expect(passed(reminder, try fixture.day(10, 22), 9))
        #expect(passed(reminder, try fixture.day(10, 23), 0))
    }

    @Test("Rule 5: 23:40 and 01:15 are both in 22–06; a date only is No time; income bands 0–2 and 8 or more")
    func patternBands() throws {
        let rows: [NativePurchaseFixture.Row] = [
            .init(amount: "1000.00", day: try fixture.day(10, 1), category: fixture.salary, purpose: .income),
            .init(amount: "20.00", day: try fixture.day(10, 3), category: fixture.shopping, hour: 23),
            .init(amount: "20.00", day: try fixture.day(10, 9), category: fixture.shopping, hour: 1),
            .init(amount: "20.00", day: try fixture.day(9, 20), category: fixture.shopping),
        ]
        let (book, events) = try fixture.book(rows)
        var purchases = NativePurchaseBook()
        for event in events.dropFirst() { purchases.update(.init(event: event, answer: .notSure)) }
        let groups = NativePurchasePatterns.groups(ledger: book, book: purchases)
        func answered(_ key: NativePatternKey) -> Int { groups.first { $0.key == key }?.answered ?? 0 }
        #expect(answered(.timeBand(3)) == 2)
        #expect(answered(.noTime) == 1)
        #expect(answered(.afterIncome(0)) == 1)
        #expect(answered(.afterIncome(2)) == 1)
        #expect(answered(.noIncome) == 1)
    }

    @Test("Rule 9: 600.00 in 6 payments with 18.00 interest is 618.00, 103.00 a payment; 1, 121, a negative fee fail")
    func financing() throws {
        let first = try fixture.day(11, 5)
        let terms = try NativePayInParts(
            count: 6, firstPayment: first, fees: fixture.money("0.00"), interest: fixture.money("18.00"))
        let preview = try NativePayInPartsSchedule.preview(price: fixture.money("600.00"), terms: terms).get()
        #expect(preview.totalPaid == (try fixture.money("618.00")))
        #expect(preview.extraCost == (try fixture.money("18.00")))
        #expect(preview.payments.map(\.total) == Array(repeating: try fixture.money("103.00"), count: 6))
        #expect(preview.payments.map(\.principal) == Array(repeating: try fixture.money("100.00"), count: 6))
        #expect(throws: DomainValidationError.self) {
            try NativePayInParts(count: 1, firstPayment: first, fees: nil, interest: nil)
        }
        #expect(throws: DomainValidationError.self) {
            try NativePayInParts(count: 121, firstPayment: first, fees: nil, interest: nil)
        }
        #expect(throws: DomainValidationError.self) {
            try NativePayInParts(count: 4, firstPayment: first, fees: fixture.money("-1.00"), interest: nil)
        }
        #expect(try NativePayInParts(count: 2, firstPayment: first, fees: nil, interest: nil).count == 2)
        #expect(try NativePayInParts(count: 120, firstPayment: first, fees: nil, interest: nil).count == 120)
    }
}
