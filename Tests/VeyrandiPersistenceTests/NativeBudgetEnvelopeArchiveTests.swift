import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

struct NativeBudgetEnvelopeArchiveTests {
    @Test func envelopeLimitsAndLimitMovesSurviveTheArchiveHistoryAndRestore() throws {
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let groceries = try VeyrandiCore.Category(metadata: metadata, name: "Groceries", color: .housing)
        let eatingOut = try VeyrandiCore.Category(metadata: metadata, name: "Eating out", color: .housing)
        let budget = try Budget(
            metadata: metadata, definition: .init(name: "Household", mode: .expenseLimit, currency: .eur))
        let owner = ScopedReference<Budget>(spaceID: space, id: budget.id)
        let rules = try [(groceries, "250"), (eatingOut, "150")].map { category, limit in
            try BudgetRule(
                metadata: metadata, budget: owner, rank: 0,
                selection: .init(categories: [.init(spaceID: space, id: category.id)]),
                limit: Money(limit, currency: .eur))
        }
        let schedule = try BudgetSchedule(
            anchor: day, cycle: .weeks(2), horizon: .init(start: day, end: day.adding(days: 27)),
            limit: Money("400", currency: .eur), rollover: .init())
        let periods = try BudgetPlan.make(budget: budget, schedule: schedule).periods
        func move(_ period: BudgetPeriod, _ amount: String) throws -> BudgetLimitMove {
            try BudgetLimitMove(
                metadata: metadata, budget: owner, period: period.id, source: rules[0].id,
                destination: rules[1].id, money: Money(amount, currency: .eur))
        }
        let first = try BudgetPlan(
            budget: budget, schedule: schedule, periods: periods, rules: rules, limitMoves: [move(periods[0], "5")])
        let base = try LedgerBook(
            spaceID: space, catalog: .init(categories: [groceries, eatingOut]), planning: .init(budgets: [first]))
        let covered = try BudgetPlan(
            budget: budget, schedule: schedule, periods: periods, rules: rules,
            limitMoves: first.limitMoves + [move(periods[1], "12.34")])
        let command = try LedgerCommand(
            identity: .init(
                payloadDigest: "cover",
                expectedRevisions: [.init(target: .budget(owner), revision: .initial)]),
            operations: [.budget(covered)], authorDeviceID: UUID(), detailedHistory: true)
        let book = try base.applying(command, at: instant).book

        let decoded = try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: space)
        #expect(decoded == book)
        let plan = try #require(decoded.planning.budgets.first)
        #expect(plan.rules.map(\.limit) == rules.map(\.limit))
        #expect(plan.limitMoves.count == 2)
        #expect(decoded.revisions.contains { $0.detailedChange != nil })

        let restored = try #require(LedgerRestore.rebuild(decoded, destination: SpaceID()).book.planning.budgets.first)
        #expect(restored.limitMoves.count == 2)
        let groceriesRule = try #require(restored.rules.first { $0.limit == (try? Money("250", currency: .eur)) })
        #expect(
            try restored.envelopeCapacity(rule: groceriesRule.id, period: restored.periods[1].id)
                == Money("237.66", currency: .eur))
    }
}
