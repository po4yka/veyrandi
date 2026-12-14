import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeGoalPreparationTests {
    @Test func explicitGoalPreparesOneSharedTargetWithoutCashMovement() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let owner = try LocalIdentity(displayName: "Synthetic goal owner")
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
        var input = NativeGoalInput(spaceID: book.spaceID)
        #expect(input.currency == nil)
        let deadline = try fixture.day.adding(days: 90)
        input.name = "Trip"; input.currency = .eur; input.deadline = deadline
        let draft = NativeDraftProjection.goal(input, try Money("300", currency: .eur))
        let preview = try draft.evaluate(
            read: read, today: fixture.day, rates: [], deviceID: fixture.device, at: fixture.instant)
        guard case .progress(let percent, let estimated) = preview else {
            Issue.record("Expected a goal projection")
            return
        }
        #expect(percent.isZero && !estimated)
        #expect(read.ledger.planning.goals.isEmpty)
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: Money("300", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.source.goal.target.id == prepared.source.target.id)
        #expect(prepared.source.target.definition.policy == .amountByDate(deadline))
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.planning.goals == [prepared.source.goal])
        #expect(accepted.planning.targets == [prepared.source.target])
        #expect(accepted.openings == book.openings)
        #expect(accepted.events == book.events)
    }
}
