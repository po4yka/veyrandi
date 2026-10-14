import Foundation
import Testing
import VeyrandiCore

struct BudgetPlanCommandTests {
    @Test func closedPeriodCannotDisappearOrBeRepricedThroughDirectCommand() throws {
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let budget = try Budget(
            metadata: metadata,
            definition: .init(name: "Closed source", mode: .expenseLimit, currency: .eur))
        let schedule = try BudgetSchedule(
            anchor: day, cycle: .weeks(2),
            horizon: .init(start: day, end: day.adding(days: 27)), limit: Money("150", currency: .eur),
            rollover: .init(mode: .signed))
        let source = try BudgetPlan.make(budget: budget, schedule: schedule)
        let first = try #require(source.periods.first)
        let closed = try BudgetPeriod(
            id: first.id, metadata: metadata, budget: first.budget,
            definition: .init(
                dates: first.definition.dates, limit: schedule.limit, rollover: schedule.rollover,
                closedSnapshot: .init(spaceID: space, id: .init())))
        let plan = try BudgetPlan(budget: budget, schedule: schedule, periods: [closed] + source.periods.dropFirst())
        let book = try LedgerBook(spaceID: space, planning: .init(budgets: [plan]))
        let changedSchedule = try BudgetSchedule(
            anchor: day, cycle: .weeks(2), horizon: schedule.horizon,
            limit: Money("200", currency: .eur), rollover: schedule.rollover)
        #expect(throws: DomainValidationError.invalidState("closed budget period requires review")) {
            try BudgetPlan.make(budget: budget, schedule: changedSchedule, retaining: plan)
        }
        let replacement = try BudgetPlan.make(budget: budget, schedule: changedSchedule)
        let command = try LedgerCommand(
            identity: .init(
                payloadDigest: "change closed",
                expectedRevisions: [.init(target: .budget(.init(spaceID: space, id: budget.id)), revision: .initial)]),
            operations: [.budget(replacement)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("closed budget period requires review")) {
            try book.applying(command, at: instant)
        }
        #expect(book.planning.budgets == [plan])
    }

    @Test func ruleCannotClaimAnAccountThatDoesNotExistInTheAcceptedBook() throws {
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let budget = try Budget(
            metadata: metadata,
            definition: .init(name: "Scoped rule", mode: .expenseLimit, currency: .eur))
        let schedule = try BudgetSchedule(
            anchor: day, cycle: .weeks(2), horizon: .init(start: day, end: day),
            limit: Money("150", currency: .eur), rollover: .init())
        let source = try BudgetPlan.make(budget: budget, schedule: schedule)
        let rule = try BudgetRule(
            metadata: metadata, budget: .init(spaceID: space, id: budget.id), rank: 0,
            selection: .init(accounts: [.init(spaceID: space, id: .init())]))
        let plan = try BudgetPlan(budget: budget, schedule: schedule, periods: source.periods, rules: [rule])
        let book = try LedgerBook(spaceID: space)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "unknown account"), operations: [.budget(plan)],
            authorDeviceID: UUID())
        #expect(throws: DomainValidationError.missingReference("budget account")) {
            try book.applying(command, at: instant)
        }
        #expect(book.planning.budgets.isEmpty)
    }
}
