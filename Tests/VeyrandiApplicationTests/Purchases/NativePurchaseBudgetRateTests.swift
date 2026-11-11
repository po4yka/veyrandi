import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// A budget with a foreign record, one rounding in the allowance, and a failed read of the currency settings. The
/// Shopping budget is 50.00 EUR unless a test states another limit; today is 20 Sep, with 11 days left.
@Suite("Native purchase check: a foreign record in the budget, the exact allowance, and a failed currency read")
struct NativePurchaseBudgetRateTests {
    let fixture: NativePurchaseFixture
    let budget: NativeBudgetPaceFixture
    let shopping: NativeBudgetPaceFixture.Named
    let today: FinancialDate
    /// 0.92 EUR for each USD on 20 Sep.
    let rate: ExchangeRateBasis

    init() throws {
        fixture = try NativePurchaseFixture()
        budget = try NativeBudgetPaceFixture()
        shopping = try budget.category("Shopping")
        today = try budget.day(9, 20)
        rate = try fixture.rate(.usd, .eur, "0.92", on: today)
    }

    /// A classified Shopping expense in `unit` on 10 Sep.
    func record(_ amount: String, unit: AccountUnit) throws -> LedgerEvent {
        try budget.record(amount, unit: unit, category: shopping, 9, 10)
    }

    func read(_ events: [LedgerEvent], limit: String = "50") throws -> FinancialEngineRead {
        let plan = try budget.plan(limit: limit, rules: [BudgetSelection(categories: [shopping.reference])])
        return try budget.read(plan, events, categories: [shopping.record])
    }

    func check(
        _ price: Money, read: FinancialEngineRead, rates: [ExchangeRateBasis]?, on day: FinancialDate? = nil,
        book: NativePurchaseBook = NativePurchaseBook()
    ) throws -> NativePurchaseCheck {
        let input = NativePurchaseCheckInput(price: price, category: shopping.record.id, reportingCurrency: .eur)
        return try NativePurchaseChecks.evaluate(
            input, read: read, rates: rates, book: book, today: day ?? today, commitments: Date())
    }

    @Test("A USD record converts in the budget: 50.00 - 9.20 - 10.00 is 30.80, and 2.80 a day for 11 days")
    func foreignRecordWithRate() throws {
        let line = try check(
            fixture.money("10.00"), read: read([record("10.00", unit: budget.dollarUnit)]), rates: [rate])
        guard case .value(let envelope) = line.envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(envelope.envelope.remaining == (try fixture.money("40.80")))
        #expect(envelope.after == (try fixture.money("30.80")))
        #expect(
            line.allowance
                == .value(.init(days: 11, before: try fixture.money("3.71"), perDay: try fixture.money("2.80"))))
    }

    @Test("Without a rate the budget is not 'no budget': the lines name each currency of its records")
    func foreignRecordWithoutRate() throws {
        let pound = fixture.pound
        let poundAccount = try Account(metadata: budget.metadata, name: "Pounds", type: .bank)
        let poundUnit = try AccountUnit(
            metadata: budget.metadata, account: .init(spaceID: budget.space, id: poundAccount.id), currency: pound)
        let plan = try budget.plan(limit: "50", rules: [BudgetSelection(categories: [shopping.reference])])
        let base = try budget.read(plan, [], categories: [shopping.record])
        let book = try LedgerBook(
            spaceID: budget.space, accounts: base.ledger.accounts + [poundAccount],
            units: base.ledger.units + [poundUnit], openings: base.ledger.openings,
            events: [record("10.00", unit: budget.dollarUnit), record("10.00", unit: poundUnit)],
            catalog: .init(categories: [shopping.record]), planning: .init(budgets: [plan]))
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: budget.space, principal: EntityID<LocalIdentity>(), storeID: UUID(),
                storeGeneration: book.generation, accessRevision: .init(spaceID: budget.space, generation: .initial)))
        let line = try check(fixture.money("10.00"), read: read, rates: [])
        let missing = NativeCheckGap.missingRate(.init(sources: [pound, .usd], target: .eur, asOf: today))
        #expect(line.envelope == .unavailable(missing))
        #expect(line.allowance == .unavailable(missing))
    }

    @Test("A budget that lacks a rate stops the search: another budget of the category is not used in silence")
    func noFallThrough() throws {
        let everything = try budget.plan(limit: "50", rules: [BudgetSelection(categories: [shopping.reference])])
        let euroOnly = try budget.plan(
            limit: "80",
            rules: [BudgetSelection(categories: [shopping.reference], accounts: [budget.accountReference])])
        let read = try budget.read(
            everything, [record("10.00", unit: budget.dollarUnit)], categories: [shopping.record], others: [euroOnly])
        let line = try check(fixture.money("10.00"), read: read, rates: [])
        let missing = NativeMissingRate(sources: [.usd], target: .eur, asOf: today)
        #expect(line.envelope == .unavailable(.missingRate(missing)))
    }

    @Test("The allowance divides the exact remainder: (16.87 - 9.204) / 2 is 3.83; rounding first would give 3.84")
    func allowanceRoundsOnce() throws {
        let rate = try fixture.rate(.usd, .eur, "0.9204", on: budget.day(9, 29))
        let line = try check(
            Money("10.00", currency: .usd), read: read([], limit: "16.87"), rates: [rate], on: budget.day(9, 29))
        guard case .value(let envelope) = line.envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(envelope.after == (try fixture.money("7.67")))
        #expect(
            line.allowance
                == .value(.init(days: 2, before: try fixture.money("8.44"), perDay: try fixture.money("3.83"))))
    }

    @Test("A failed currency read names no rate; lines in one currency work; the wait and the total are unavailable")
    func failedRead() throws {
        var book = NativePurchaseBook()
        book.settings.payPerHour = try fixture.money("18.00")
        let plain = try check(fixture.money("90.00"), read: read([]), rates: nil, book: book)
        guard case .value(let envelope) = plain.envelope else {
            Issue.record("No envelope")
            return
        }
        #expect(envelope.after == (try fixture.money("-40.00")))
        #expect(plain.workHours == .value(try ExactDecimal("5")))
        #expect(plain.waitDays == .unavailable(.currencySettingsUnavailable))
        #expect(plain.similar == .value(.init(count: 0, total: .currencySettingsUnavailable)))

        let foreign = try check(Money("90.00", currency: .usd), read: read([]), rates: nil, book: book)
        #expect(foreign.envelope == .unavailable(.currencySettingsUnavailable))
        #expect(foreign.allowance == .unavailable(.currencySettingsUnavailable))
        #expect(foreign.workHours == .unavailable(.currencySettingsUnavailable))

        let foreignRecord = try check(
            fixture.money("10.00"), read: read([record("10.00", unit: budget.dollarUnit)]), rates: nil)
        #expect(foreignRecord.envelope == .unavailable(.currencySettingsUnavailable))
    }

    @Test("The price currency stands in only for loaded settings with no reporting currency")
    func fallbackOnlyWhenLoaded() throws {
        let price = try Money("120.00", currency: .usd)
        let read = try read([])
        func days(_ rates: [ExchangeRateBasis]?) throws -> NativeCheckLine<Int> {
            let todayRates = try NativeRatesToday.forPurchase(
                price: price, read: read, rates: rates, reportingCurrency: nil, today: today)
            return try NativeCommitments.waitDays(for: price, commitments: [], rates: todayRates, at: Date())
        }
        #expect(try days([]) == .value(7))
        #expect(try days(nil) == .unavailable(.currencySettingsUnavailable))
    }
}
