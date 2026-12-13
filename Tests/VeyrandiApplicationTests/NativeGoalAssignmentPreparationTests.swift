import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeGoalAssignmentPreparationTests {
    @Test func explicitSourcePreparesExactReceivedCashWithoutMovement() throws {
        let fixture = try NativeEntryFixture()
        let cash = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: fixture.space, id: target.id))
        let book = try cash.applying(
            fixture.command("goal", [.fundingTarget(target), .goal(goal)]), at: fixture.instant
        ).book
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: fixture.space, principal: .init(), storeID: UUID(),
                storeGeneration: book.generation, accessRevision: .init(spaceID: fixture.space, generation: .initial)))
        var input = try NativeGoalAssignmentInput(
            goal: .init(goal: goal, target: target), cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(input.source == nil)
        #expect(throws: DomainValidationError.missingReference("funding source")) {
            try NativeGoalAssignmentPreparation.prepare(
                input, amount: Money("100", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.source = .accountUnit(.init(spaceID: fixture.space, id: fixture.sourceUnit.id))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try NativeGoalAssignmentPreparation.prepare(
                input, amount: Money("100", currency: .usd), read: read, deviceID: fixture.device, at: fixture.instant)
        }
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try NativeGoalAssignmentPreparation.prepare(
                input, amount: Money("501", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        }
        let draft = NativeDraftProjection.assignment(input, try Money("100", currency: .eur))
        let preview = try draft.evaluate(
            read: read, today: fixture.day, rates: [], deviceID: fixture.device, at: fixture.instant)
        guard case .progress(let percent, let estimated) = preview else {
            Issue.record("Expected a projection of assigned cash")
            return
        }
        #expect(percent == ExactDecimal(integer: 33) && !estimated)
        #expect(read.ledger.planning.allocations.isEmpty)
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try NativeDraftProjection.assignment(input, Money("501", currency: .eur)).evaluate(
                read: read, today: fixture.day, rates: [], deviceID: fixture.device, at: fixture.instant)
        }
        let prepared = try NativeGoalAssignmentPreparation.prepare(
            input, amount: Money("100", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.review.allocation.id == input.allocationID)
        #expect(prepared.review.basis == read.basis)
        #expect(prepared.review.timeZoneIdentifier == "GMT")
        #expect(prepared.review.allocation.assignment.source == input.source)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.events == book.events)
        #expect(accepted.openings == book.openings)
        #expect(accepted.planning.allocations == [prepared.review.allocation])
    }
}
