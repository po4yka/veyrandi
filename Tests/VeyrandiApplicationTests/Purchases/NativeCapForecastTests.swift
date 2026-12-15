import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native cap forecast: the actual crossing and the planned payments of the period")
struct NativeCapForecastTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func planned(
        _ amount: String, on day: FinancialDate, category: VeyrandiCore.Category?, currency: Currency = .eur,
        direction: ObligationDirection = .payable
    ) throws -> RepeatingPaymentPlan {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.entry.instant)
        let terms = try RecurrenceTerms(
            metadata: metadata, effective: .init(start: day, end: day),
            settings: .init(
                schedule: .monthly(every: 1, day: day.day), clock: .init(timeZoneIdentifier: "Europe/Berlin")))
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Jacket", terms: [.init(spaceID: fixture.space, id: terms.id)])
        return try RepeatingPaymentPlan(
            payment: .init(metadata: metadata, direction: direction, rule: .init(spaceID: fixture.space, id: rule.id)),
            rule: rule,
            terms: [
                .init(
                    recurrence: .init(terms: terms, anchor: day), amount: Money(amount, currency: currency),
                    isEstimate: false, account: .init(spaceID: fixture.space, id: fixture.unit(currency).id),
                    category: category.map { .init(spaceID: fixture.space, id: $0.id) }, note: nil)
            ])
    }

    private func status(
        spent: String, plans: [RepeatingPaymentPlan], rates: [ExchangeRateBasis]? = []
    ) throws -> NativeCapStatus {
        let (base, _) = try fixture.book([
            .init(amount: spent, day: fixture.day(10, 12), category: fixture.shopping)
        ])
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: base.accounts, units: base.units, openings: base.openings,
            events: base.events, catalog: base.catalog, planning: .init(repeatingPayments: plans))
        return try NativeCommitments.status(
            fixture.shopping.id, period: .weekly, limit: fixture.money("100.00"), read: fixture.entry.read(book),
            rates: rates, today: fixture.day(10, 14))
    }

    @Test("80.00 spent and a planned 30.00 Shopping payment that week: 80.00 + 30.00 − 100.00 = forecast over by 10.00")
    func forecastOver() throws {
        let status = try status(
            spent: "80.00", plans: [planned("30.00", on: fixture.day(10, 16), category: fixture.shopping)])
        #expect(status.period == (try FinancialDateRange(start: fixture.day(10, 12), end: fixture.day(10, 18))))
        #expect(status.spent == .value(try fixture.money("80.00")))
        #expect(status.over == nil)
        #expect(status.left == (try fixture.money("20.00")))
        #expect(status.forecast == .value(try fixture.money("110.00")))
        #expect(status.forecastOver == (try fixture.money("10.00")))
    }

    @Test("92.00 + 15.00 − 100.00 = over by 7.00 (actual); an actual crossing shows no forecast line")
    func actualOver() throws {
        let (base, _) = try fixture.book([
            .init(amount: "92.00", day: fixture.day(10, 12), category: fixture.shopping),
            .init(amount: "15.00", day: fixture.day(10, 14), category: fixture.shopping),
        ])
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: base.accounts, units: base.units, openings: base.openings,
            events: base.events, catalog: base.catalog,
            planning: .init(repeatingPayments: [planned("30.00", on: fixture.day(10, 16), category: fixture.shopping)]))
        let status = try NativeCommitments.status(
            fixture.shopping.id, period: .weekly, limit: fixture.money("100.00"), read: fixture.entry.read(book),
            rates: [], today: fixture.day(10, 14))
        #expect(status.over == (try fixture.money("7.00")))
        #expect(status.forecastOver == nil)
    }

    @Test("A planned income of the category is not planned spending")
    func plannedIncome() throws {
        let income = try planned(
            "30.00", on: fixture.day(10, 16), category: fixture.shopping, direction: .receivable)
        let status = try status(spent: "80.00", plans: [income])
        #expect(status.spent == .value(try fixture.money("80.00")))
        #expect(status.forecast == nil)
    }

    @Test("A payment of a subcategory counts; one of another category, of the next week, or within the cap does not")
    func scope() throws {
        let clothes = try status(
            spent: "80.00", plans: [planned("30.00", on: fixture.day(10, 18), category: fixture.clothes)])
        #expect(clothes.forecastOver == (try fixture.money("10.00")))
        let other = try status(
            spent: "80.00",
            plans: [
                planned("30.00", on: fixture.day(10, 16), category: fixture.eatingOut),
                planned("30.00", on: fixture.day(10, 16), category: nil),
                planned("30.00", on: fixture.day(10, 19), category: fixture.shopping),
            ])
        #expect(other.forecast == nil)
        #expect(other.forecastOver == nil)
        let equal = try status(
            spent: "80.00", plans: [planned("20.00", on: fixture.day(10, 16), category: fixture.shopping)])
        #expect(equal.forecast == .value(try fixture.money("100.00")))
        #expect(equal.forecastOver == nil)
    }

    @Test("A record pays a bill as of its financial date and appears once in the forecast", arguments: [11, 12])
    func futureLinkedPayment(dueDay: Int) throws {
        let today = try fixture.day(10, 14)
        let future = try fixture.day(10, 16)
        let (base, _) = try fixture.book([.init(amount: "100", day: future, category: fixture.shopping)])
        let plan = try planned("100", on: fixture.day(10, dueDay), category: fixture.shopping)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: base.accounts, units: base.units, openings: base.openings,
            events: base.events, catalog: base.catalog, planning: .init(repeatingPayments: [plan]))
        let slot = try fixture.day(10, dueDay)
        let row = try #require(
            try NativeOccurrenceAgenda.occurrence(plan: plan.payment.id, slot: slot, in: book, asOf: today))
        let prepared = try NativeOccurrenceCommands.link(
            row, record: base.events[0].id, amount: fixture.money("100"), read: fixture.entry.read(book),
            stamp: .init(operationID: UUID(), deviceID: fixture.entry.device, instant: fixture.entry.instant))
        let linked = try book.applying(prepared.command, at: fixture.entry.instant).book
        let before = try NativeOccurrenceAgenda.occurrence(plan: plan.payment.id, slot: slot, in: linked, asOf: today)
        #expect(before?.status == .overdue)
        #expect(before?.remaining == (try fixture.money("100")))
        #expect(before?.unlinked.isZero == true)
        let cap = try NativeCommitments.status(
            fixture.shopping.id, period: .weekly, limit: fixture.money("70"), read: fixture.entry.read(linked),
            rates: [], today: today)
        #expect(cap.spent == .value(try fixture.money("0")))
        #expect(cap.forecast == .value(try fixture.money("100")))
        let after = try NativeOccurrenceAgenda.occurrence(plan: plan.payment.id, slot: slot, in: linked, asOf: future)
        #expect(after?.status == .paid)
    }

    @Test("A planned payment in a currency with no rate makes the forecast not available; the spent amount stays")
    func missingRate() throws {
        let today = try fixture.day(10, 14)
        let plan = try planned("30.00", on: fixture.day(10, 16), category: fixture.shopping, currency: .usd)
        let none = try status(spent: "80.00", plans: [plan])
        #expect(none.spent == .value(try fixture.money("80.00")))
        #expect(none.forecast == .missingRate(.init(sources: [.usd], target: .eur, asOf: today)))
        #expect(none.forecastOver == nil)
        let rated = try status(spent: "80.00", plans: [plan], rates: [fixture.rate(.usd, .eur, "0.92", on: today)])
        #expect(rated.forecastOver == (try fixture.money("7.60")))
    }
}
