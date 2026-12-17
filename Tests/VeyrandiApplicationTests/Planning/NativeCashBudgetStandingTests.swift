import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCashBudgetStandingTests {
    let fixture: NativeEntryFixture

    init() throws { fixture = try NativeEntryFixture() }

    private func evaluate(setAside: String, spent: [String]) throws
        -> (NativeCashBudgetStanding, NativeBudgetBarShares?)
    {
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var owner = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        owner.name = "Food cash"; owner.category = .named("Groceries"); owner.currency = .eur
        owner.cycle = .weeks(1)
        let saved = try NativeCashBudgetPreparation.prepare(
            owner, read: fixture.read(book), deviceID: fixture.device, at: fixture.instant)
        book = try book.applying(saved.command, at: fixture.instant).book
        var assignment = NativeCashBudgetAssignmentInput(
            budget: saved.source, period: saved.source.plan.periods[0], cutoff: fixture.day, timeZoneIdentifier: "UTC")
        assignment.source = .pool
        let assigned = try NativeCashBudgetAssignmentPreparation.prepare(
            assignment, amount: Money(setAside, currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        book = try book.applying(assigned.command, at: fixture.instant).book
        for amount in spent {
            var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
            draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
            draft.category = .init(spaceID: fixture.space, id: saved.source.category.id)
            let entry = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: .eur)), read: fixture.read(book),
                deviceID: fixture.device, instant: fixture.instant)
            book = try book.applying(entry.command, at: fixture.instant).book
        }
        let plan = try #require(book.planning.budgets.first { $0.budget.id == saved.source.plan.budget.id })
        let evaluation = try NativeBudgetAnalysis.evaluate(plan, read: fixture.read(book), cutoff: fixture.day)
        let bar = NativeBudgetBarShares.rows(read: try fixture.read(book), today: fixture.day)[plan.budget.id]
        return (NativeCashBudgetStanding(plan: plan, results: evaluation.calculation.value, today: fixture.day), bar)
    }

    private func money(_ quantity: ExactQuantity?) -> Money? {
        quantity.flatMap(NativeMoneyDisplay.displayAmountIfAvailable)?.money
    }

    @Test func spendingAboveTheMoneySetAsideIsOverByTheDifference() throws {
        let (standing, bar) = try evaluate(setAside: "20", spent: ["30.80", "9"])

        guard case .over(let over) = standing.figure else {
            Issue.record("Expected an over figure, got \(standing.figure)")
            return
        }
        #expect(money(over) == (try Money("19.80", currency: .eur)))
        #expect(money(standing.setAside) == (try Money("20", currency: .eur)))
        #expect(money(standing.spent) == (try Money("39.80", currency: .eur)))
        #expect(!standing.isConverted)
        #expect(bar?.status == .over)
        #expect(bar?.overBy?.money == (try Money("19.80", currency: .eur)))
    }

    @Test func spendingBelowTheMoneySetAsideLeavesTheDifference() throws {
        let (standing, bar) = try evaluate(setAside: "20", spent: ["15.50"])

        guard case .left(let left) = standing.figure else {
            Issue.record("Expected a left figure, got \(standing.figure)")
            return
        }
        #expect(money(left) == (try Money("4.50", currency: .eur)))
        #expect(bar?.status == .within)
        #expect(bar?.remaining?.money == (try Money("4.50", currency: .eur)))
    }

    @Test func spendingExactlyTheMoneySetAsideLeavesZero() throws {
        let (standing, _) = try evaluate(setAside: "20", spent: ["20"])

        guard case .left(let left) = standing.figure else {
            Issue.record("Expected a left figure, got \(standing.figure)")
            return
        }
        #expect(money(left) == (try Money("0", currency: .eur)))
    }
}
