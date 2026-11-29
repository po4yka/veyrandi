import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePurchaseReviewAvailabilityTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func reviewed() throws -> (ledger: LedgerBook, book: NativePurchaseBook, event: EntityID<LedgerEvent>) {
        let (ledger, events) = try fixture.book([
            .init(amount: "100.00", day: fixture.day(10, 1), category: fixture.shopping, currency: .usd)
        ])
        return (ledger, NativePurchaseBook(settings: .init(reviewCategories: [fixture.shopping.id])), events[0])
    }

    @Test func reviewsAndRemindersAnswerFromTheLedger() throws {
        let today = try fixture.day(10, 20)
        let (ledger, book, event) = try reviewed()
        let rate = try fixture.rate(.usd, .eur, "0.50", on: today)
        let eligible = try #require(
            NativePurchaseReviews.eligibleIfAvailable(
                ledger: ledger, book: book, reportingCurrency: .eur, rates: [rate], today: today))
        #expect(eligible.map(\.event) == [event])
        let due = try #require(
            NativePurchaseReviews.dueIfAvailable(
                ledger: ledger, book: book, reportingCurrency: .eur, rates: [rate], today: today))
        #expect(due.map(\.event) == [event])
        let requests = try #require(
            NativePurchaseReminders.requestsIfAvailable(
                ledger: ledger, book: book, reportingCurrency: .eur, rates: [rate], today: today))
        #expect(
            requests
                == (try NativePurchaseReminders.requests(
                    ledger: ledger, book: book, reportingCurrency: .eur, rates: [rate], today: today)))
        #expect(NativePurchaseReviews.returnRemindersIfAvailable(ledger: ledger, book: book, today: today).isEmpty)
    }

    @Test func aReviewDateOutOfRangeLeavesTheReviewsUnavailable() throws {
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        let (ledger, _) = try fixture.book([
            .init(amount: "100.00", day: last, category: fixture.shopping)
        ])
        let book = NativePurchaseBook(settings: .init(reviewCategories: [fixture.shopping.id]))
        let today = try fixture.day(10, 20)
        #expect(
            NativePurchaseReviews.eligibleIfAvailable(
                ledger: ledger, book: book, reportingCurrency: .eur, rates: [], today: today) == nil)
        #expect(
            NativePurchaseReviews.dueIfAvailable(
                ledger: ledger, book: book, reportingCurrency: .eur, rates: [], today: today) == nil)
        #expect(
            NativePurchaseReminders.requestsIfAvailable(
                ledger: ledger, book: book, reportingCurrency: .eur, rates: [], today: today) == nil)
    }

    @Test func aWalletCaptureBecomesAnExpenseOnlyWhilePending() throws {
        let (book, _) = try fixture.book([])
        let read = try fixture.entry.read(book)
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.entry.sourceUnit.id)
        let stamp = (deviceID: fixture.entry.device, instant: fixture.entry.instant)
        var capture = try NativeWalletCapture(
            amount: fixture.money("42.80"), merchant: "Cafe Lumen", card: "Source",
            capturedAt: fixture.berlin(10, 14, 12, 0), timeZoneIdentifier: "Europe/Berlin")
        let prepared = try #require(
            NativeWalletConfirmation.prepareIfAvailable(capture, unit: unit, category: nil, read: read, stamp: stamp))
        #expect(prepared.command.operations.count == 1)
        capture.state = .rejected
        #expect(
            NativeWalletConfirmation.prepareIfAvailable(capture, unit: unit, category: nil, read: read, stamp: stamp)
                == nil)
    }
}
