import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase check: a rollover budget whose earlier period has a record in another currency")
struct NativePurchaseBudgetRolloverTests {
    let fixture: NativePurchaseFixture
    let budget: NativeBudgetPaceFixture
    let shopping: NativeBudgetPaceFixture.Named
    let today: FinancialDate
    let plan: BudgetPlan
    let selection: BudgetSelection

    init() throws {
        fixture = try NativePurchaseFixture()
        budget = try NativeBudgetPaceFixture()
        shopping = try budget.category("Shopping")
        today = try budget.day(10, 20)
        selection = BudgetSelection(categories: [shopping.reference])
        plan = try budget.plan(limit: "50", rules: [selection], rollover: .init(mode: .positiveOnly))
    }

    func envelope(
        _ events: [LedgerEvent], rates: [ExchangeRateBasis]?, others: [BudgetPlan] = []
    ) throws -> NativeCheckLine<NativeEnvelopeAfter> {
        let read = try budget.read(plan, events, categories: [shopping.record], others: others)
        let input = NativePurchaseCheckInput(
            price: try fixture.money("10.00"), category: shopping.record.id, reportingCurrency: .eur)
        return try NativePurchaseChecks.evaluate(
            input, read: read, rates: rates, book: NativePurchaseBook(), today: today, commitments: Date()
        ).envelope
    }

    func earlierRecord() throws -> LedgerEvent {
        try budget.record("10.00", unit: budget.dollarUnit, category: shopping, 9, 10)
    }

    @Test("With a rate the carry is known: 50.00 + (50.00 - 9.20) is 90.80 left, and 80.80 after 10.00")
    func withRate() throws {
        let rate = try fixture.rate(.usd, .eur, "0.92", on: today)
        guard case .value(let line) = try envelope([earlierRecord()], rates: [rate]) else {
            Issue.record("No envelope")
            return
        }
        #expect(line.envelope.remaining == (try fixture.money("90.80")))
        #expect(line.after == (try fixture.money("80.80")))
        #expect(line.isEstimated)
    }

    @Test("Without a rate in the budget or the price the line is exact")
    func exactLine() throws {
        guard case .value(let line) = try envelope([], rates: []) else {
            Issue.record("No envelope")
            return
        }
        #expect(line.after == (try fixture.money("90.00")))
        #expect(!line.isEstimated)
    }

    @Test("Without a rate the line names the currency of the earlier period, and no other budget stands in")
    func withoutRate() throws {
        let missing = NativeMissingRate(sources: [.usd], target: .eur, asOf: today)
        #expect(try envelope([earlierRecord()], rates: []) == .unavailable(.missingRate(missing)))
        let euroOnly = try budget.plan(
            limit: "80",
            rules: [BudgetSelection(categories: [shopping.reference], accounts: [budget.accountReference])])
        #expect(
            try envelope([earlierRecord()], rates: [], others: [euroOnly]) == .unavailable(.missingRate(missing)))
    }

    @Test("A failed currency read shows the settings gap, not 'no budget'")
    func failedRead() throws {
        #expect(try envelope([earlierRecord()], rates: nil) == .unavailable(.currencySettingsUnavailable))
    }

    @Test("A record in another currency in each period: the line names both")
    func bothPeriods() throws {
        let now = try budget.record("10.00", unit: budget.unit, category: shopping, 10, 5)
        #expect(try envelope([earlierRecord(), now], rates: []).isMissing(sources: [.usd]))
        let poundAccount = try Account(metadata: budget.metadata, name: "Pounds", type: .bank)
        let poundUnit = try AccountUnit(
            metadata: budget.metadata, account: .init(spaceID: budget.space, id: poundAccount.id),
            currency: fixture.pound)
        let base = try budget.read(plan, [], categories: [shopping.record])
        let events = [
            try earlierRecord(), try budget.record("10.00", unit: poundUnit, category: shopping, 10, 5),
        ]
        let book = try LedgerBook(
            spaceID: budget.space, accounts: base.ledger.accounts + [poundAccount],
            units: base.ledger.units + [poundUnit], openings: base.ledger.openings, events: events,
            catalog: .init(categories: [shopping.record]), planning: .init(budgets: [plan]))
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: budget.space, principal: EntityID<LocalIdentity>(), storeID: UUID(),
                storeGeneration: book.generation, accessRevision: .init(spaceID: budget.space, generation: .initial)))
        let input = NativePurchaseCheckInput(
            price: try fixture.money("10.00"), category: shopping.record.id, reportingCurrency: .eur)
        let line = try NativePurchaseChecks.evaluate(
            input, read: read, rates: [], book: NativePurchaseBook(), today: today, commitments: Date())
        #expect(line.envelope.isMissing(sources: [fixture.pound, .usd]))
    }

    @Test("A budget without a limit keeps 'no budget', also with a record in another currency")
    func noLimit() throws {
        let unlimited = try budget.plan(limit: nil, rules: [selection], rollover: .init(mode: .positiveOnly))
        let read = try budget.read(unlimited, [earlierRecord()], categories: [shopping.record])
        let input = NativePurchaseCheckInput(
            price: try fixture.money("10.00"), category: shopping.record.id, reportingCurrency: .eur)
        let line = try NativePurchaseChecks.evaluate(
            input, read: read, rates: [], book: NativePurchaseBook(), today: today, commitments: Date())
        #expect(line.envelope == .unavailable(.noBudget))
    }
}

extension NativeCheckLine {
    fileprivate func isMissing(sources: [Currency]) -> Bool {
        guard case .unavailable(.missingRate(let rate)) = self else { return false }
        return rate.sources == sources
    }
}
