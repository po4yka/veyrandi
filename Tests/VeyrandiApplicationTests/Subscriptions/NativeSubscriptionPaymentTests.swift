import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native subscription payment")
struct NativeSubscriptionPaymentTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }
    var instant: Date { fixture.metadata.createdAt }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    @Test("A charge on or before today with no linked record is due with its price")
    func dueCharge() throws {
        let book = try engine.expenses([("Shop", "40.00", fixture.day(2026, 9, 20))])
        let plan = try engine.monthly("News", "7.00")
        let due = try #require(NativeSubscriptionPayment.due(plan, book: book, on: fixture.today))
        #expect(due.day == (try fixture.day(2026, 9, 22)))
        #expect(due.amount == (try fixture.money("7.00")))
        #expect(NativeSubscriptionPayment.due(plan, book: book, on: try fixture.day(2026, 9, 21)) == nil)
    }

    @Test("Mark as paid records the expense and the record links to the subscription")
    func markAsPaid() throws {
        let book = try engine.expenses([("Shop", "40.00", fixture.day(2026, 9, 20))])
        let plan = try engine.monthly("News", "7.00")
        let unit = try #require(NativeSubscriptionPayment.suggestedUnit(plan, book: book, currency: .eur))
        let prepared = try NativeSubscriptionPayment.record(
            plan, paid: .init(amount: fixture.money("7.00"), day: fixture.day(2026, 9, 22), unit: unit),
            read: fixture.read(book), deviceID: UUID(), at: instant)
        let after = try book.applying(prepared.command, at: instant).book
        #expect(after.events.count == book.events.count + 1)
        let component = try #require(NativeSubscriptionPayment.component(of: prepared))
        let linked = try plan.changingChargeLink(component, linked: true, book: after, on: fixture.today, at: instant)
        #expect(linked.actualLinks.map(\.actual.id) == [component])
        #expect(NativeSubscriptionPayment.due(linked, book: after, on: fixture.today) == nil)
    }

    @Test(
        "A linked record counts for the charge from 7 days before it",
        arguments: [(15, true), (14, false)])
    func earlyWindow(day: Int, paid: Bool) throws {
        let book = try engine.expenses([("Shop", "40.00", fixture.day(2026, 9, 20))])
        let plan = try engine.monthly("News", "7.00")
        let (linked, after) = try paidPlan(plan, book: book, on: fixture.day(2026, 9, day))
        let due = NativeSubscriptionPayment.due(linked, book: after, on: fixture.today)
        #expect((due == nil) == paid)
        #expect(due.map(\.earliest) == (paid ? nil : try fixture.day(2026, 9, 15)))
    }

    private func paidPlan(
        _ plan: SubscriptionPlan, book: LedgerBook, on day: FinancialDate
    ) throws -> (SubscriptionPlan, LedgerBook) {
        let unit = try #require(NativeSubscriptionPayment.suggestedUnit(plan, book: book, currency: .eur))
        let prepared = try NativeSubscriptionPayment.record(
            plan, paid: .init(amount: fixture.money("7.00"), day: day, unit: unit),
            read: fixture.read(book), deviceID: UUID(), at: instant)
        let after = try book.applying(prepared.command, at: instant).book
        let component = try #require(NativeSubscriptionPayment.component(of: prepared))
        let linked = try plan.changingChargeLink(component, linked: true, book: after, on: fixture.today, at: instant)
        return (linked, after)
    }

    @Test("Payments to link are records with the payee or with the price of the subscription")
    func suggestedCharges() throws {
        let book = try engine.expenses([
            ("Shop", "40.00", fixture.day(2026, 9, 20)),
            ("Kiosk", "7.00", fixture.day(2026, 9, 22)),
            ("Kiosk", "7.00", fixture.day(2026, 6, 22)),
        ])
        let plan = try engine.monthly("News", "7.00")
        let all = NativeSubscriptionStatus.chargeChoices(plan, book: book, through: fixture.today)
        let suggested = NativeSubscriptionStatus.suggestedCharges(plan, book: book, through: fixture.today)
        #expect(all.count == 3)
        #expect(suggested.map(\.component.amount) == [try fixture.money("7.00")])
        #expect(suggested.first?.event.dates.financialDate == (try fixture.day(2026, 9, 22)))
    }
}
