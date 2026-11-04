import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The one rate that "Add a rate" fills.
@Suite("Native purchase check: the rate to add")
struct NativePurchaseMissingRateTests {
    let fixture: NativePurchaseFixture
    let today: FinancialDate

    init() throws {
        fixture = try NativePurchaseFixture()
        today = try fixture.day(10, 20)
    }

    func check(
        envelope: NativeCheckGap = .noBudget, hours: NativeCheckGap = .setPayBasis,
        total: NativeNetTotal = .currencySettingsUnavailable,
        wait: NativeCheckLine<NativeRequiredWait> = .value(.init(days: 0, threshold: nil))
    ) throws -> NativePurchaseCheck {
        .init(
            price: try fixture.money("10.00"), envelope: .unavailable(envelope), allowance: .unavailable(envelope),
            workHours: .unavailable(hours), goalDelay: .unavailable(.noGoal),
            similar: .value(.init(count: 1, total: total)), yearlyCost: nil, parts: nil, wait: wait)
    }

    @Test("The rate to add follows the sheet: budget, work hours, similar total, wait")
    func order() throws {
        func rate(_ target: Currency) -> NativeMissingRate { .init(sources: [.usd], target: target, asOf: today) }
        let wait = NativeCheckLine<NativeRequiredWait>.unavailable(.missingRate(rate(fixture.pound)))
        let total = NativeNetTotal.missingRate(rate(.eur))

        #expect(try check().missingRate(includingTotal: true) == nil)
        #expect(try check(wait: wait).missingRate(includingTotal: true) == rate(fixture.pound))
        #expect(try check(total: total, wait: wait).missingRate(includingTotal: true) == rate(.eur))
        let hours = try check(hours: .missingRate(rate(.usd)), total: total, wait: wait)
        #expect(hours.missingRate(includingTotal: true) == rate(.usd))
        let budgeted = try check(
            envelope: .missingRate(rate(.gel)), hours: .missingRate(rate(.usd)), total: total, wait: wait)
        #expect(budgeted.missingRate(includingTotal: true) == rate(.gel))
    }

    @Test("Hidden amounts hide the similar total and its caption, so the total alone offers no rate to add")
    func hiddenTotal() throws {
        let rate = NativeMissingRate(sources: [.usd], target: .eur, asOf: today)
        #expect(try check(total: .missingRate(rate)).missingRate(includingTotal: false) == nil)
        #expect(try check(total: .missingRate(rate)).missingRate(includingTotal: true) == rate)
    }

    @Test("A Wallet draft in USD names the rate; with 0.92 EUR for each USD, 50.00 - 9.20 is 40.80")
    func walletDraft() throws {
        let budget = try NativeBudgetPaceFixture()
        let shopping = try budget.category("Shopping")
        let day = try budget.day(9, 20)
        let plan = try budget.plan(limit: "50", rules: [BudgetSelection(categories: [shopping.reference])])
        let read = try budget.read(plan, [], categories: [shopping.record])
        let draft = NativePurchaseCheckInput(price: try Money("10.00", currency: .usd), category: shopping.record.id)
        func line(rates: [ExchangeRateBasis]) throws -> NativeCheckLine<NativeEnvelopeAfter> {
            try NativePurchaseChecks.envelopeLine(
                draft, read: read,
                rates: .forPurchase(price: draft.price, read: read, rates: rates, reportingCurrency: .eur, today: day),
                today: day)
        }
        #expect(try line(rates: []).missingRate == .init(sources: [.usd], target: .eur, asOf: day))
        guard case .value(let value) = try line(rates: [fixture.rate(.usd, .eur, "0.92", on: day)]) else {
            Issue.record("No envelope")
            return
        }
        #expect(value.after == (try fixture.money("40.80")))
    }

    @Test("A failed currency read names no rate to add")
    func failedRead() throws {
        #expect(try check(envelope: .currencySettingsUnavailable).missingRate(includingTotal: true) == nil)
    }
}
