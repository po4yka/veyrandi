import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase check, parts, refunds, reminders, and restore")
struct NativePurchaseFollowUpTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    @Test func installmentPreviewRequiresPositivePayments() throws {
        let zero = try fixture.money("0")
        let terms = try NativePayInParts(count: 3, firstPayment: fixture.day(11, 5), fees: zero, interest: zero)
        let invalid = try NativePayInPartsSchedule.preview(price: fixture.money("0.02"), terms: terms)
        #expect(invalid == .failure(.zeroPrincipal))
        let fees = try NativePayInParts(
            count: 3, firstPayment: terms.firstPayment, fees: fixture.money("0.03"), interest: zero)
        let withFees = try NativePayInPartsSchedule.preview(price: fixture.money("0.02"), terms: fees)
        #expect(withFees == .failure(.zeroPrincipal))
        let valid = try NativePayInPartsSchedule.preview(price: fixture.money("0.03"), terms: terms).get()
        let penny = try fixture.money("0.01")
        #expect(valid.payments.map(\.total) == [penny, penny, penny])
    }

    @Test("600.00 in four monthly parts with 24.00 fees; 100.00 in three; no interest is not available")
    func payInParts() throws {
        let price = try fixture.money("600.00")
        let terms = try NativePayInParts(
            count: 4, firstPayment: fixture.day(11, 5), fees: fixture.money("24.00"), interest: fixture.money("0"))
        guard case .success(let preview) = try NativePayInPartsSchedule.preview(price: price, terms: terms) else {
            Issue.record("No preview")
            return
        }
        #expect(preview.totalPaid == (try fixture.money("624.00")))
        #expect(preview.extraCost == (try fixture.money("24.00")))
        #expect(preview.payments.map(\.total) == Array(repeating: try fixture.money("156.00"), count: 4))
        #expect(preview.payments.map(\.fee) == Array(repeating: try fixture.money("6.00"), count: 4))
        #expect(
            preview.payments.map(\.day) == [
                try fixture.day(11, 5), try fixture.day(12, 5), try FinancialDate(year: 2027, month: 1, day: 5),
                try FinancialDate(year: 2027, month: 2, day: 5),
            ])
        let three = try NativePayInParts(
            count: 3, firstPayment: fixture.day(11, 5), fees: fixture.money("0"), interest: fixture.money("0"))
        let schedule = try NativePayInPartsSchedule.preview(price: fixture.money("100.00"), terms: three)
        guard case .success(let split) = schedule else {
            Issue.record("No split")
            return
        }
        let principals = try [fixture.money("33.33"), fixture.money("33.33"), fixture.money("33.34")]
        #expect(split.payments.map(\.principal) == principals)
        let open = try NativePayInParts(
            count: 3, firstPayment: fixture.day(11, 5), fees: fixture.money("0"), interest: nil)
        #expect(try NativePayInPartsSchedule.preview(price: price, terms: open) == .failure(.enterInterest))
    }

    @Test("The check: envelope over by 40.00, allowance after, 5 work hours, similar purchases, and gaps")
    func purchaseCheck() throws {
        let budget = try NativeBudgetPaceFixture()
        let shopping = try budget.category("Shopping")
        let plan = try budget.plan(limit: "50", rules: [BudgetSelection(categories: [shopping.reference])])
        let read = try budget.read(plan, [], categories: [shopping.record])
        var book = NativePurchaseBook()
        let today = try budget.day(9, 20)
        let price = try Money("90.00", currency: .eur)
        let input = NativePurchaseCheckInput(price: price, category: shopping.record.id, repeats: .monthly)
        let gaps = try NativePurchaseChecks.evaluate(
            input, read: read, rates: [], book: book, today: today, commitments: Date())
        #expect(gaps.workHours == .unavailable(.setPayBasis))
        book.settings.payPerHour = try Money("18.00", currency: .eur)
        let check = try NativePurchaseChecks.evaluate(
            input, read: read, rates: [], book: book, today: today, commitments: Date())
        guard case .value(let envelope) = check.envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(envelope.envelope.remaining == (try Money("50", currency: .eur)))
        #expect(envelope.after == (try Money("-40.00", currency: .eur)))
        #expect(
            check.allowance
                == .value(
                    .init(
                        days: 11, before: try Money("4.55", currency: .eur), perDay: try Money("0.00", currency: .eur),
                        shortBy: try Money("40.00", currency: .eur))))
        #expect(check.workHours == .value(ExactRational(try ExactDecimal("5"))))
        #expect(check.similar == .value(.init(count: 0, total: .value(try Money("0", currency: .eur)))))
        #expect(check.yearlyCost == (try Money("1080.00", currency: .eur)))
        #expect(check.waitDays == .value(1))
        #expect(check.goalDelay == .unavailable(.noGoal))
        let none = NativePurchaseCheckInput(price: price)
        let uncategorized = try NativePurchaseChecks.evaluate(
            none, read: read, rates: [], book: book, today: today, commitments: Date())
        #expect(uncategorized.envelope == .unavailable(.chooseCategory))
        #expect(uncategorized.similar == .unavailable(.chooseCategory))
        let dollars = NativePurchaseCheckInput(price: try Money("90.00", currency: .usd), category: shopping.record.id)
        let other = try NativePurchaseChecks.evaluate(
            dollars, read: read, rates: [], book: book, today: today, commitments: Date())
        let rate = NativeMissingRate(sources: [.usd], target: .eur, asOf: today)
        #expect(other.envelope == .unavailable(.missingRate(rate)))
    }

    @Test("A refund is its own record up to the purchase amount, on or after its date")
    func refund() throws {
        let (book, events) = try fixture.book([
            .init(amount: "120.00", day: fixture.day(10, 10), category: fixture.shopping, payee: fixture.store)
        ])
        let expense = try #require(book.events.first { $0.id == events[0] })
        let read = try fixture.entry.read(book)
        let stamp = (fixture.entry.device, fixture.entry.instant)
        let command = try NativePurchaseRefund.prepare(
            of: expense, amount: fixture.money("120.00"), on: fixture.day(10, 20), read: read, stamp: stamp)
        let after = try book.applying(command, at: fixture.entry.instant).book
        let refund = try #require(after.events.first { $0.id != expense.id })
        #expect(refund.components.map(\.purpose) == [.refund])
        #expect(refund.components.first?.counterparty?.id == fixture.store.id)
        #expect(refund.content.movements.first?.amount == (try fixture.money("120.00")))
        #expect(refund.content.classifications.first?.category?.id == fixture.shopping.id)
        #expect(throws: DomainValidationError.self) {
            try NativePurchaseRefund.prepare(
                of: expense, amount: fixture.money("120.01"), on: fixture.day(10, 20), read: read, stamp: stamp)
        }
        #expect(throws: DomainValidationError.self) {
            try NativePurchaseRefund.prepare(
                of: expense, amount: fixture.money("10.00"), on: fixture.day(10, 9), read: read, stamp: stamp)
        }
    }

    @Test("Reminders: the review day and two days before a return; past days are left out")
    func reminders() throws {
        let (book, events) = try fixture.book([
            .init(amount: "80.00", day: fixture.day(10, 10), category: fixture.shopping),
            .init(amount: "90.00", day: fixture.day(9, 1), category: fixture.shopping),
        ])
        var purchases = NativePurchaseBook(settings: .init(reviewCategories: [fixture.shopping.id]))
        var review = purchases.review(for: events[0])
        review.returnBy = try fixture.day(10, 30)
        purchases.update(review)
        let requests = try NativePurchaseReminders.requests(
            ledger: book, book: purchases, reportingCurrency: .eur, rates: [], today: fixture.day(10, 20))
        #expect(requests.map(\.day) == [try fixture.day(10, 24), try fixture.day(10, 28)])
        #expect(requests.map(\.kind) == [.review, .returnWindow])
        #expect(requests.allSatisfy { $0.id.allSatisfy { $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" } })
        #expect(
            requests.map(\.link)
                == Array(
                    repeating: .purchaseReview(spaceID: book.spaceID.rawValue, eventID: events[0].rawValue), count: 2))
    }

    @Test("A wait that ends gets one reminder that opens its decide sheet, never before the end")
    func waitEnded() throws {
        let (book, _) = try fixture.book([])
        let evening = try NativePurchaseWait(
            name: "Lamp", price: fixture.money("240.00"), startedAt: fixture.berlin(10, 22, 19, 30), tierDays: 7,
            timeZoneIdentifier: "Europe/Berlin")
        let morning = try NativePurchaseWait(
            name: "Desk", price: fixture.money("240.00"), startedAt: fixture.berlin(10, 21, 8, 0), tierDays: 1,
            timeZoneIdentifier: "Europe/Berlin")
        var decided = try NativePurchaseWait(
            name: "Chair", price: fixture.money("240.00"), startedAt: fixture.berlin(10, 22, 8, 0), tierDays: 1,
            timeZoneIdentifier: "Europe/Berlin")
        try decided.decide(.skipped, desire: nil, at: try fixture.berlin(10, 22, 9, 0))
        let purchases = NativePurchaseBook(waits: [evening, morning, decided])
        let requests = try NativePurchaseReminders.requests(
            ledger: book, book: purchases, reportingCurrency: .eur, rates: [], today: fixture.day(10, 20))
        #expect(requests.map(\.day) == [try fixture.day(10, 22), try fixture.day(10, 30)])
        #expect(requests.map(\.kind) == [.waitEnded, .waitEnded])
        let space = book.spaceID.rawValue
        #expect(
            requests.map(\.link) == [
                .purchaseWait(spaceID: space, waitID: morning.id), .purchaseWait(spaceID: space, waitID: evening.id),
            ])
    }

    @Test("Restore moves every reference to its new identity and drops what the restore did not keep")
    func restore() throws {
        let (book, events) = try fixture.book([
            .init(amount: "80.00", day: fixture.day(10, 10), category: fixture.shopping, payee: fixture.store)
        ])
        let october = try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))
        let capRule = NativeCommitmentRule.cap(
            category: fixture.shopping.id, period: .weekly, limit: try fixture.money("100"))
        let challenge = try NativeSpendingChallenge(
            name: "Store", period: october, payees: [fixture.store.id], allowance: fixture.money("0"))
        var purchases = NativePurchaseBook(
            commitments: [.init(rule: capRule)], challenges: [challenge],
            settings: .init(reviewCategories: [fixture.shopping.id]))
        purchases.update(.init(event: events[0], answer: .worthIt))
        purchases.update(.init(event: .init(), answer: .notSure))
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        let moved = try purchases.restoring(from: fixture.space, using: restored)
        let newEvent = try #require(restored.book.events.first)
        let newShopping = try #require(restored.book.catalog.categories.first { $0.name == "Shopping" })
        let newStore = try #require(restored.book.catalog.counterparties.first { $0.name == "Store" })
        #expect(moved.reviews.map(\.event) == [newEvent.id])
        #expect(moved.settings.reviewCategories == [newShopping.id])
        #expect(moved.challenges.first?.payees == [newStore.id])
        let cap = NativeCommitmentRule.cap(category: newShopping.id, period: .weekly, limit: try fixture.money("100"))
        #expect(moved.commitments.first?.rule == cap)
        #expect(throws: DomainValidationError.self) {
            try purchases.restoring(from: restored.book.spaceID, using: restored)
        }
    }

    @Test("Wallet payments wait for their own book; untagged ones go to the open book")
    func walletRouting() throws {
        let mine = UUID()
        let other = UUID()
        let base = NativeWalletInboxEntry(
            amount: "5.00", currency: "EUR", merchant: "Cafe", card: "", capturedAt: Date(timeIntervalSince1970: 0),
            timeZoneIdentifier: "UTC", spaceID: other)
        let untagged = NativeWalletInboxEntry(
            amount: "5.00", currency: "EUR", merchant: "Cafe", card: "", capturedAt: Date(timeIntervalSince1970: 0),
            timeZoneIdentifier: "UTC")
        #expect(!NativeWalletInbox.belongs(base, to: mine))
        #expect(NativeWalletInbox.belongs(base, to: other))
        #expect(NativeWalletInbox.belongs(untagged, to: mine))
    }

    @Test("A purchase from a check with no wait is decided at once and is not early")
    func checkDecision() throws {
        let now = Date(timeIntervalSince1970: 1_792_000_000)
        var wait = try NativePurchaseWait(
            name: "Cable", price: fixture.money("12.00"), startedAt: now, tierDays: 0, timeZoneIdentifier: "UTC")
        try wait.decide(.bought(event: nil), desire: nil, at: now)
        #expect(!wait.decidedEarly)
        try wait.decide(.bought(event: .init()), desire: nil, at: now)
        #expect(throws: DomainValidationError.self) { try wait.decide(.skipped, desire: nil, at: now) }
    }
}
