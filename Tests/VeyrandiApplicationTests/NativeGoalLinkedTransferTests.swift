import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A goal with a linked savings account takes a contribution from another account as one command: the transfer into
/// the savings account and the assignment from it.
struct NativeGoalLinkedTransferTests {
    let fixture: NativeEntryFixture
    let book: LedgerBook
    let goal: NativeGoalSource

    init() throws {
        fixture = try NativeEntryFixture()
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeGoalInput(spaceID: base.spaceID)
        input.name = "Bike"; input.currency = .eur; input.account = fixture.destinationUnit.id
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: try Money("600", currency: .eur), read: try fixture.read(base), deviceID: fixture.device,
            at: fixture.instant)
        book = try base.applying(prepared.command, at: fixture.instant).book
        goal = prepared.source
    }

    func assignment(transfer: Bool) -> NativeGoalAssignmentInput {
        var input = NativeGoalAssignmentInput(goal: goal, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.source = .accountUnit(.init(spaceID: book.spaceID, id: fixture.destinationUnit.id))
        input.transferFrom = transfer ? fixture.sourceUnit.id : nil
        return input
    }

    @Test func theTransferAndTheAssignmentAreOneCommand() throws {
        let prepared = try NativeGoalAssignmentPreparation.prepare(
            assignment(transfer: true), amount: try Money("150", currency: .eur), read: try fixture.read(book),
            deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.operations.count == 2)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        let event = try #require(accepted.events.last)
        #expect(
            event.movements.map(\.amount).sorted { $0.amount < $1.amount } == [
                try Money("-150", currency: .eur), try Money("150", currency: .eur),
            ])
        #expect(accepted.planning.allocations.map(\.assignment.money) == [try Money("150", currency: .eur)])
    }

    @Test func withoutTheTransferTheSavingsAccountCannotBackMoreThanItHolds() throws {
        #expect(throws: (any Error).self) {
            let prepared = try NativeGoalAssignmentPreparation.prepare(
                assignment(transfer: false), amount: try Money("150", currency: .eur), read: try fixture.read(book),
                deviceID: fixture.device, at: fixture.instant)
            _ = try book.applying(prepared.command, at: fixture.instant)
        }
    }

    @Test func aTransferNeedsALinkedAccountAndAnotherSourceAccount() throws {
        var same = assignment(transfer: true)
        same.transferFrom = fixture.destinationUnit.id
        #expect(throws: DomainValidationError.self) {
            _ = try NativeGoalAssignmentPreparation.prepare(
                same, amount: try Money("10", currency: .eur), read: try fixture.read(book), deviceID: fixture.device,
                at: fixture.instant)
        }
    }
}
