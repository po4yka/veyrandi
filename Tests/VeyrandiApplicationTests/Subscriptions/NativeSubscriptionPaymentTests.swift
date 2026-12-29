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
        let (owned, plan, unit) = try ownedPlan()
        let prepared = try NativeSubscriptionPayment.prepare(
            plan, paid: paid("7.00", on: fixture.day(2026, 9, 22), unit: unit), read: fixture.read(owned),
            deviceID: UUID(), at: instant)
        #expect(prepared.command.operations.count == 2)
        let after = try owned.applying(prepared.command, at: instant).book
        #expect(after.events.count == owned.events.count + 1)
        let component = try #require(NativeSubscriptionPayment.component(of: prepared))
        let linked = try #require(after.planning.subscriptions.first)
        #expect(linked.actualLinks.map(\.actual.id) == [component])
        #expect(NativeSubscriptionPayment.due(linked, book: after, on: fixture.today) == nil)
        #expect(try after.applying(prepared.command, at: instant).replayed)
    }

    @Test("A record of a payment has the mark of the service of its subscription")
    func markOfARecord() throws {
        for service in ["netflix", nil] {
            let (owned, plan, unit) = try ownedPlan(service: service)
            let prepared = try NativeSubscriptionPayment.prepare(
                plan, paid: paid("7.00", on: fixture.day(2026, 9, 22), unit: unit), read: fixture.read(owned),
                deviceID: UUID(), at: instant)
            let after = try owned.applying(prepared.command, at: instant).book
            let component = try #require(NativeSubscriptionPayment.component(of: prepared))
            let event = try #require(after.event(containing: component))
            let other = try #require(after.events.first { $0.id != event.id })
            let brand = service.flatMap(NativeServiceCatalog.brand)
            #expect(
                NativeEntityIdentity.record(event, in: after)
                    == (brand.map { .subscription(nil, service: $0) } ?? .uncategorized))
            #expect(NativeEntityIdentity.record(other, in: after) == .uncategorized)
        }
    }

    @Test("A payment survives an earlier record from another device")
    func concurrentRecord() throws {
        let (owned, plan, unit) = try ownedPlan()
        let prepared = try NativeSubscriptionPayment.prepare(
            plan, paid: paid("7.00", on: fixture.day(2026, 9, 22), unit: unit), read: fixture.read(owned),
            deviceID: UUID(), at: instant)
        let other = try NativeSubscriptionPayment.record(
            plan, paid: paid("3.00", on: fixture.day(2026, 9, 21), unit: unit), read: fixture.read(owned),
            deviceID: UUID(), at: instant)
        let merged = try owned.applying(other.command, at: instant).book.applying(prepared.command, at: instant).book
        #expect(merged.events.count == owned.events.count + 2)
        #expect(merged.planning.subscriptions.first?.actualLinks.count == 1)
    }

    @Test("A payment that also changes the subscription is refused")
    func paymentWithOtherChanges() throws {
        let (owned, plan, unit) = try ownedPlan()
        let prepared = try NativeSubscriptionPayment.prepare(
            plan, paid: paid("7.00", on: fixture.day(2026, 9, 22), unit: unit), read: fixture.read(owned),
            deviceID: UUID(), at: instant)
        guard case .reviewedSubscription(let review) = prepared.command.operations[1] else {
            Issue.record("The payment has no subscription review")
            return
        }
        let value = review.plan
        let narrowed = try SubscriptionPlan(
            subscription: value.subscription, rule: value.rule, recurrences: value.recurrences, terms: value.terms,
            access: value.access, reportingCurrency: .usd, horizon: value.horizon, actualLinks: value.actualLinks)
        let changed = try ReviewedSubscriptionOwner(
            plan: narrowed, original: plan, basis: review.basis, cutoff: review.cutoff,
            timeZoneIdentifier: review.timeZoneIdentifier, preparedAt: instant)
        let command = try LedgerCommand(
            identity: .init(
                payloadDigest: "changed", expectedRevisions: prepared.command.identity.expectedRevisions),
            operations: [prepared.command.operations[0], .reviewedSubscription(changed)], authorDeviceID: UUID(),
            detailedHistory: true)
        #expect(throws: DomainValidationError.conflict) { try owned.applying(command, at: instant) }
    }

    private func ownedPlan(
        service: String? = nil
    ) throws -> (LedgerBook, SubscriptionPlan, ScopedReference<AccountUnit>) {
        let book = try engine.expenses([("Shop", "40.00", fixture.day(2026, 9, 20))])
        let plan = try NativeSubscriptionEditing.profile(
            engine.monthly("News", "7.00"), profile: .init(service: service), at: instant)
        let owned = try LedgerBook(
            spaceID: book.spaceID, accounts: book.accounts, units: book.units, openings: book.openings,
            events: book.events, catalog: book.catalog, planning: .init(subscriptions: [plan]))
        return (owned, plan, try #require(NativeSubscriptionPayment.suggestedUnit(plan, book: owned, currency: .eur)))
    }

    @Test("A review with an expense that it does not link is refused")
    func unrelatedExpense() throws {
        let (owned, plan, unit) = try ownedPlan()
        let read = try fixture.read(owned)
        let paid = try self.paid("7.00", on: fixture.day(2026, 9, 22), unit: unit)
        let prepared = try NativeSubscriptionPayment.prepare(
            plan, paid: paid, read: read, deviceID: UUID(), at: instant)
        let other = try NativeSubscriptionPayment.record(
            plan, paid: paid, read: read, deviceID: UUID(), at: instant)
        let command = try LedgerCommand(
            identity: .init(
                payloadDigest: "unrelated", expectedRevisions: prepared.command.identity.expectedRevisions),
            operations: [other.command.operations[0], prepared.command.operations[1]], authorDeviceID: UUID(),
            detailedHistory: true)
        #expect(throws: DomainValidationError.conflict) { try owned.applying(command, at: instant) }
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

    @Test("A late payment stays with its charge when the next charge has its own payment")
    func latePayment() throws {
        let day = { try fixture.day(2026, $0, $1) }
        let charges = try [day(10, 24), day(11, 24)]
        let unpaid = { try NativeSubscriptionPayment.unpaid(charges, payments: $0) }
        #expect(try unpaid([day(11, 18), day(11, 24)]).isEmpty)
        #expect(try unpaid([day(11, 18)]) == [day(10, 24)])
        #expect(try unpaid([day(11, 24), day(11, 25)]) == [day(10, 24)])
        #expect(try unpaid([day(10, 24)]) == [day(11, 24)])
    }

    @Test("A linked refund does not count as a payment")
    func linkedRefund() throws {
        let book = try engine.expenses([("Shop", "40.00", fixture.day(2026, 9, 20))])
        let plan = try engine.monthly("News", "7.00")
        let unit = try #require(book.units.first)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .refund, amount: fixture.money("7.00"))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: component.id), unit: unit,
            amount: fixture.money("7.00"))
        let refund = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: fixture.day(2026, 9, 22), recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
        let after = try LedgerBook(
            spaceID: book.spaceID, accounts: book.accounts, units: book.units, openings: book.openings,
            events: book.events + [refund], catalog: book.catalog)
        let linked = try plan.changingChargeLink(
            component.id, linked: true, book: after, on: fixture.today, at: instant)
        #expect(NativeSubscriptionPayment.due(linked, book: after, on: fixture.today) != nil)
    }

    @Test("A weekly charge that is paid one day late does not pay the next charge")
    func lateWeeklyPayment() throws {
        let charges = try [fixture.day(2026, 10, 5), fixture.day(2026, 10, 12)]
        let unpaid = try NativeSubscriptionPayment.unpaid(charges, payments: [fixture.day(2026, 10, 6)])
        #expect(unpaid == [charges[1]])
    }

    private func paid(
        _ amount: String, on day: FinancialDate, unit: ScopedReference<AccountUnit>
    ) throws -> NativeSubscriptionPaid {
        .init(amount: try fixture.money(amount), day: day, unit: unit, today: fixture.today, timeZoneIdentifier: "UTC")
    }

    private func paidPlan(
        _ plan: SubscriptionPlan, book: LedgerBook, on day: FinancialDate
    ) throws -> (SubscriptionPlan, LedgerBook) {
        let unit = try #require(NativeSubscriptionPayment.suggestedUnit(plan, book: book, currency: .eur))
        let prepared = try NativeSubscriptionPayment.record(
            plan, paid: paid("7.00", on: day, unit: unit),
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
