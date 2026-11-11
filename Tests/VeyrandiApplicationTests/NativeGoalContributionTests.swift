import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Goal contributions: history, a withdrawal, a reversal with its reason, and the monthly suggestion.
final class NativeGoalContributionTests {
    let fixture: NativeEntryFixture
    var book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    func money(_ value: String) throws -> Money { try Money(value, currency: .eur) }

    func goal(monthly: String? = nil, reserve: String? = nil) throws -> NativeGoalSource {
        var input = NativeGoalInput(spaceID: book.spaceID)
        input.name = "Bike"; input.currency = .eur
        input.monthlyContribution = try monthly.map(money)
        input.minimumReserve = try reserve.map(money)
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: try money("600"), read: try fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        book = try book.applying(prepared.command, at: fixture.instant).book
        return try source(prepared.source.goal.id)
    }

    func source(_ id: EntityID<SavingsGoal>) throws -> NativeGoalSource {
        let goal = try #require(book.planning.goals.first { $0.id == id })
        return try .init(goal: goal, target: try #require(book.planning.targets.first { $0.id == goal.target.id }))
    }

    @discardableResult
    func assign(
        _ amount: String, to goal: NativeGoalSource, period: FinancialDateRange? = nil, protected: Bool = false
    ) throws -> FundingAllocation {
        var input = NativeGoalAssignmentInput(goal: goal, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.source = .pool; input.period = period; input.protected = protected
        let prepared = try NativeGoalAssignmentPreparation.prepare(
            input, amount: try money(amount), read: try fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        book = try book.applying(prepared.command, at: fixture.instant).book
        return prepared.review.allocation
    }

    func release(
        _ amount: String?, of allocation: FundingAllocation, goal: NativeGoalSource, reason: String? = nil,
        confirmed: Bool = false
    ) throws {
        var input = NativeGoalReleaseInput(
            goal: goal, allocation: allocation.id, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.reason = reason; input.confirmed = confirmed
        let prepared = try NativeGoalReleasePreparation.prepare(
            input, amount: try amount.map(money), read: try fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        book = try book.applying(prepared.command, at: fixture.instant).book
    }

    @Test func aWithdrawalLeavesTheRestOfTheContribution() throws {
        let goal = try goal()
        let allocation = try assign("100", to: goal)
        try release("30", of: allocation, goal: goal)
        let history = NativeGoalContributions.history(of: try source(goal.goal.id), in: book)
        #expect(history.count == 1)
        #expect(history[0].remaining == (try money("70")))
        #expect(history[0].releases.map(\.money) == [try money("30")])
        #expect(history[0].isReversed == false)
    }

    @Test func aReversalReleasesTheWholeContributionAndKeepsItsReason() throws {
        let goal = try goal()
        let allocation = try assign("100", to: goal)
        try release("30", of: allocation, goal: goal)
        #expect(throws: DomainValidationError.self) { try release(nil, of: allocation, goal: goal) }
        try release(nil, of: allocation, goal: goal, reason: "Assigned twice")
        let history = NativeGoalContributions.history(of: try source(goal.goal.id), in: book)
        #expect(history[0].remaining.isZero)
        #expect(history[0].isReversed)
        #expect(history[0].releases.last?.reason == "Assigned twice")
        #expect(history[0].releases.last?.money == (try money("70")))
    }

    @Test func aWithdrawalAboveTheContributionIsRefused() throws {
        let goal = try goal()
        let allocation = try assign("100", to: goal)
        #expect(throws: (any Error).self) { try release("100.01", of: allocation, goal: goal) }
    }

    @Test func aMonthlyGoalSuggestsTheMonthOnceUntilItIsAccepted() throws {
        let goal = try goal(monthly: "25")
        let suggestion = try #require(
            NativeGoalContributions.suggestion(for: try source(goal.goal.id), in: book, today: fixture.day))
        #expect(suggestion.amount == (try money("25")))
        #expect(suggestion.month.contains(fixture.day))
        try assign("25", to: goal, period: suggestion.month)
        #expect(NativeGoalContributions.suggestion(for: try source(goal.goal.id), in: book, today: fixture.day) == nil)
        let manual = try self.goal()
        #expect(NativeGoalContributions.suggestion(for: manual, in: book, today: fixture.day) == nil)
    }

    @Test func aReleaseBelowTheMinimumReserveNeedsConfirmation() throws {
        let goal = try goal(reserve: "300")
        let allocation = try assign("500", to: goal)
        #expect(throws: (any Error).self) { try release("300", of: allocation, goal: goal) }
        try release("300", of: allocation, goal: goal, confirmed: true)
        let history = NativeGoalContributions.history(of: try source(goal.goal.id), in: book)
        #expect(history[0].remaining == (try money("200")))
    }

    @Test func aProtectedContributionNeedsConfirmation() throws {
        let goal = try goal()
        let allocation = try assign("100", to: goal, protected: true)
        #expect(throws: (any Error).self) { try release("10", of: allocation, goal: goal) }
        try release("10", of: allocation, goal: goal, confirmed: true)
        let history = NativeGoalContributions.history(of: try source(goal.goal.id), in: book)
        #expect(history[0].remaining == (try money("90")))
    }

    @Test func aWithdrawalOfEverythingIsNotAReversal() throws {
        let goal = try goal()
        let allocation = try assign("100", to: goal)
        try release("100", of: allocation, goal: goal, reason: "car")
        let entry = NativeGoalContributions.history(of: try source(goal.goal.id), in: book)[0]
        #expect(entry.remaining.isZero)
        #expect(entry.isReversed == false)
        #expect(entry.releases[0].reason == nil)
    }
}
