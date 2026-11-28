import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetGoalCompanionTests {
    private func applied(_ family: String) throws -> (NativePlanningDraftBoundaryFixture.Sample, LedgerBook) {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let book = try sample.read.ledger.applying(sample.command, at: sample.fixture.instant).book
        return (sample, book)
    }

    private func archived(_ target: FundingTarget) throws -> FundingTarget {
        let metadata = try RecordMetadata(
            spaceID: target.metadata.spaceID, createdAt: target.metadata.createdAt, state: .archived)
        return try FundingTarget(id: target.id, metadata: metadata, name: target.name, definition: target.definition)
    }

    private func archived(_ budget: Budget) throws -> Budget {
        let metadata = try RecordMetadata(
            spaceID: budget.metadata.spaceID, createdAt: budget.metadata.createdAt, state: .archived)
        return Budget(id: budget.id, metadata: metadata, definition: budget.definition)
    }

    @Test func aBudgetEvaluationMatchesTheThrowingCall() throws {
        let (sample, book) = try applied("budget")
        let plan = try #require(book.planning.budgets.first)
        let read = try sample.fixture.read(book)
        let cutoff = sample.fixture.day
        let expected = try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: cutoff, rates: [])
        let evaluation = NativeBudgetAnalysis.evaluateIfAvailable(plan, read: read, cutoff: cutoff, rates: [])
        #expect(evaluation == expected)
    }

    @Test func aDisplayAmountNeedsAMoneyUnit() throws {
        let tie = MoneyCalculations.quantity(try Money("6.915", currency: .eur))
        let expected = try NativeBudgetAnalysis.displayAmount(tie)
        #expect(NativeBudgetAnalysis.displayAmountIfAvailable(tie)?.money == expected.money)
        let plain = ExactQuantity(value: .zero, unit: .scalar)
        #expect(NativeBudgetAnalysis.displayAmountIfAvailable(plain) == nil)
    }

    @Test func envelopeFiguresAndMinimumsMatchTheThrowingCalls() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([plan]))
        let period = try fixture.september(plan)
        let expected = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: period, read: read, cutoff: fixture.today, rates: [])
        let figures = NativeBudgetEnvelopeAnalysis.envelopesIfAvailable(
            plan, period: period, read: read, cutoff: fixture.today, rates: [])
        #expect(figures == expected)
        let input = try NativeBudgetInput(editing: plan)
        let minimums = NativeBudgetPreparation.envelopeMinimumsIfAvailable(input)
        #expect(minimums == (try NativeBudgetPreparation.envelopeMinimums(input)))
        let over = try #require(figures?.first)
        #expect(over.overAmount == over.remaining?.negated())
    }

    @Test func aBudgetCanBeEditedAndReviewedAgainUnlessItIsCashOrArchived() throws {
        let (_, book) = try applied("budget")
        let plan = try #require(book.planning.budgets.first)
        let input = try #require(NativeBudgetInput.editingIfAvailable(plan))
        #expect(input.budgetID == plan.budget.id)
        let fresh = try #require(input.startingFreshReviewIfAvailable())
        #expect(fresh.budgetID == input.budgetID && fresh.operationID != input.operationID)
        let gone = try BudgetPlan(
            budget: archived(plan.budget), schedule: plan.schedule, periods: plan.periods, rules: plan.rules)
        #expect(NativeBudgetInput.editingIfAvailable(gone) == nil)
        let (_, cashBook) = try applied("cashNamed")
        let cash = try #require(cashBook.planning.budgets.first)
        #expect(NativeBudgetInput.editingIfAvailable(cash) == nil)
    }

    @Test func aTotalOfMoneyIsNilWhenItCannotBeAdded() throws {
        let euros = [try Money("1.50", currency: .eur), try Money("2.25", currency: .eur)]
        #expect(Money.totalIfRepresentable(euros, currency: .eur) == (try Money("3.75", currency: .eur)))
        #expect(Money.totalIfRepresentable(euros, currency: .usd) == nil)
    }

    @Test func aGoalEvaluationMatchesTheThrowingCall() throws {
        let (sample, book) = try applied("goal")
        let goal = try #require(book.planning.goals.first)
        let read = try sample.fixture.read(book)
        let expected = try NativeGoalAnalysis.evaluate(
            goalID: goal.id, read: read, cutoff: sample.fixture.day, rates: [])
        let evaluation = NativeGoalAnalysis.evaluateIfAvailable(
            goalID: goal.id, read: read, cutoff: sample.fixture.day, rates: [])
        #expect(evaluation == expected)
    }

    @Test func aGoalCanBeEditedAndReviewedAgainUnlessItsTargetIsInactive() throws {
        let (_, book) = try applied("goal")
        let goal = try #require(book.planning.goals.first)
        let target = try #require(book.planning.targets.first { goal.target.id == $0.id })
        let source = try NativeGoalSource(goal: goal, target: target)
        let input = try #require(NativeGoalInput.editingIfAvailable(source))
        #expect(input.goalID == goal.id)
        let fresh = try #require(input.startingFreshReviewIfAvailable())
        #expect(fresh.goalID == input.goalID)
        let gone = try NativeGoalSource(goal: goal, target: archived(target))
        #expect(NativeGoalInput.editingIfAvailable(gone) == nil)
    }
}
