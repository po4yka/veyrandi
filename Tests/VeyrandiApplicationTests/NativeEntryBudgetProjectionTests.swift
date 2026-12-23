import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("The budget amount that remains after an entry draft")
struct NativeEntryBudgetProjectionTests {
    let budget: NativeBudgetPaceFixture
    let food: NativeBudgetPaceFixture.Named
    let other: NativeBudgetPaceFixture.Named
    let plan: BudgetPlan
    let today: FinancialDate

    init() throws {
        budget = try NativeBudgetPaceFixture()
        food = try budget.category("Food")
        other = try budget.category("Other")
        plan = try budget.plan(limit: "100", rules: [BudgetSelection(categories: [food.reference])])
        today = try budget.day(9, 20)
    }

    private func euro(_ value: String) throws -> Money { try Money(value, currency: .eur) }

    private func draft(
        _ category: NativeBudgetPaceFixture.Named?, on date: FinancialDate? = nil, unit: AccountUnit? = nil
    ) -> NativeEntryDraft {
        var draft = NativeEntryDraft(spaceID: budget.space, date: date ?? today, inputLocaleIdentifier: "en_US")
        draft.source = .init(spaceID: budget.space, id: (unit ?? budget.unit).id)
        draft.category = category?.reference
        return draft
    }

    private func outcome(
        _ draft: NativeEntryDraft, _ amount: Money, events: [LedgerEvent] = [], plan: BudgetPlan? = nil,
        categories: [VeyrandiCore.Category] = [], rates: [ExchangeRateBasis] = []
    ) throws -> NativeEntryBudgetOutcome? {
        try NativeEntryBudgetProjection(
            read: budget.read(plan ?? self.plan, events, categories: [food.record, other.record] + categories),
            today: today, rates: rates, deviceID: UUID(), instant: budget.instant.addingTimeInterval(1)
        ).evaluate(draft, amounts: .init(amount: amount))
    }

    @Test("100.00 less the saved 30.00 and the new 12.50 is 57.50 until the end of the period")
    func newExpense() throws {
        let saved = try budget.record("30.00", unit: budget.unit, category: food, 9, 5)
        let result = try #require(try outcome(draft(food), euro("12.50"), events: [saved]))
        #expect(result.remaining.money == (try euro("57.50")))
        #expect(result.over == nil)
        #expect(result.end == (try budget.day(9, 30)))
    }

    @Test("An edit replaces the saved amount and does not count it two times")
    func edit() throws {
        let saved = try budget.record("30.00", unit: budget.unit, category: food, 9, 5)
        let read = try budget.read(plan, [saved], categories: [food.record, other.record])
        let editing = try NativeEntryDraft.editing(saved, book: read.ledger)
        #expect(try outcome(editing, euro("40.00"), events: [saved])?.remaining.money == euro("60.00"))
        #expect(try outcome(editing, euro("30.00"), events: [saved])?.remaining.money == euro("70.00"))
        var moved = editing
        moved.category = other.reference
        #expect(try outcome(moved, euro("30.00"), events: [saved]) == nil)
    }

    @Test("An amount above the limit gives the overspend as a positive amount")
    func over() throws {
        let result = try #require(try outcome(draft(food), euro("112.00")))
        #expect(result.over?.money == (try euro("12.00")))
        #expect(result.remaining.money == (try euro("-12.00")))
        #expect(try outcome(draft(food), euro("100.00"))?.over == nil)
    }

    @Test("A category in a parent that the budget covers counts, as it does in the budget")
    func child() throws {
        let child = try VeyrandiCore.Category(
            metadata: budget.metadata, name: "Bakery", parent: food.reference, color: .housing)
        #expect(
            try outcome(draft(.init(record: child)), euro("10.00"), categories: [child])?.remaining.money
                == euro("90.00"))
    }

    @Test("No line when no budget covers the record, and for a day in no period or in a period that ended")
    func notApplicable() throws {
        #expect(try outcome(draft(other), euro("10.00")) == nil)
        #expect(try outcome(draft(nil), euro("10.00")) == nil)
        #expect(try outcome(draft(food, on: budget.day(8, 20)), euro("10.00")) == nil)
        let inactive = try budget.inactivePlan(limit: "100")
        #expect(try outcome(draft(food), euro("10.00"), plan: inactive) == nil)
        #expect(try outcome(draft(food), euro("10.00"), plan: budget.plan(limit: nil)) == nil)
        var income = draft(nil)
        income.kind = .income
        #expect(try outcome(income, euro("10.00"), plan: budget.plan(limit: "100")) == nil)
    }

    @Test("A later day in the period counts, and a day in the next period uses the limit of that period")
    func laterDays() throws {
        #expect(try outcome(draft(food, on: budget.day(9, 28)), euro("10.00"))?.remaining.money == euro("90.00"))
        let saved = try budget.record("30.00", unit: budget.unit, category: food, 9, 5)
        let next = try #require(
            try outcome(draft(food, on: budget.day(10, 2)), euro("10.00"), events: [saved]))
        #expect(next.remaining.money == (try euro("90.00")))
        #expect(next.end == (try budget.day(10, 31)))
    }

    @Test(
        "No line for the next period while the balance that it carries can still change",
        arguments: [
            RolloverMode.positiveOnly, .signed,
        ])
    func provisionalCarry(mode: RolloverMode) throws {
        let rolling = try budget.plan(
            limit: "100", rules: [BudgetSelection(categories: [food.reference])], rollover: .init(mode: mode))
        let saved = try budget.record("30.00", unit: budget.unit, category: food, 9, 5)
        let next = try draft(food, on: budget.day(10, 2))
        #expect(try outcome(next, euro("10.00"), events: [saved], plan: rolling) == nil)
        #expect(
            try outcome(draft(food), euro("10.00"), events: [saved], plan: rolling)?.remaining.money == euro("60.00"))
    }

    @Test("A record in another currency gives an estimate with a rate and no line without a rate")
    func currency() throws {
        let entry = draft(food, unit: budget.dollarUnit)
        let amount = try Money("10.00", currency: .usd)
        #expect(try outcome(entry, amount) == nil)
        let rate = try NativePurchaseFixture().rate(.usd, .eur, "0.92", on: today)
        let result = try #require(try outcome(entry, amount, rates: [rate]))
        #expect(result.remaining.money == (try euro("90.80")))
        #expect(result.remaining.isEstimated)
    }
}
