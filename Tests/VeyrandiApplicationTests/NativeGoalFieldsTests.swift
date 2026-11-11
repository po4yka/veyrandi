import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A goal names a linked savings account, a minimum reserve, and a monthly contribution, and keeps them on edit.
struct NativeGoalFieldsTests {
    let fixture: NativeEntryFixture
    let book: LedgerBook
    let read: FinancialEngineRead

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        read = try fixture.read(book)
    }

    func input() -> NativeGoalInput {
        var input = NativeGoalInput(spaceID: book.spaceID)
        input.name = "Bike"; input.currency = fixture.sourceUnit.currency
        return input
    }

    func money(_ value: String) throws -> Money { try Money(value, currency: fixture.sourceUnit.currency) }

    @Test func aGoalStoresItsLinkedAccountReserveAndMonthlyContribution() throws {
        var input = input()
        input.account = fixture.sourceUnit.id
        input.minimumReserve = try money("50")
        input.monthlyContribution = try money("25")
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: try money("600"), read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.source.goal.account == .init(spaceID: book.spaceID, id: fixture.sourceUnit.id))
        #expect(prepared.source.target.definition.minimumReserve == (try money("50")))
        #expect(prepared.source.target.definition.policy == .recurringContribution(try money("25"), everyCycles: 1))
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        let edited = try NativeGoalInput(
            editing: try .init(
                goal: try #require(accepted.planning.goals.first), target: try #require(accepted.planning.targets.first)
            ))
        #expect(edited.account == fixture.sourceUnit.id)
        #expect(edited.minimumReserve == (try money("50")))
        #expect(edited.monthlyContribution == (try money("25")))
        #expect(edited.deadline == nil)
    }

    @Test func aDeadlineAndAMonthlyContributionCannotBothBeSet() throws {
        var input = input()
        input.deadline = try fixture.day.adding(days: 30)
        input.monthlyContribution = try money("25")
        #expect(throws: DomainValidationError.self) {
            _ = try NativeGoalPreparation.prepare(
                input, amount: try money("600"), read: read, deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func theLinkedAccountMustBeAnActiveUnitInTheGoalCurrency() throws {
        var input = input()
        input.account = .init()
        #expect(throws: DomainValidationError.self) {
            _ = try NativeGoalPreparation.prepare(
                input, amount: try money("600"), read: read, deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func aProtectedAssignmentKeepsItsProtection() throws {
        let goal = try NativeGoalPreparation.prepare(
            input(), amount: try money("600"), read: read, deviceID: fixture.device, at: fixture.instant)
        let accepted = try book.applying(goal.command, at: fixture.instant).book
        var assignment = NativeGoalAssignmentInput(
            goal: goal.source, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        assignment.source = .pool
        assignment.protected = true
        let reviewed = try NativeGoalAssignmentPreparation.prepare(
            assignment, amount: try money("10"), read: try fixture.read(accepted), deviceID: fixture.device,
            at: fixture.instant)
        #expect(reviewed.review.allocation.assignment.protected)
    }
}
