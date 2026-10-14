import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

private enum AssignmentStorageFailure: Error { case save, acknowledgement }

struct NativeGoalAssignmentRecoveryTests {
    @Test func assignmentFailurePreservesCashAndLostAcknowledgementReplaysAfterMidnight() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("assignment.store")
        let writer = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let before = try await seed(fixture, writer: writer)
        let goal = try #require(before.ledger.planning.goals.first)
        let command = try assignment(fixture, read: before, goal: goal, amount: "100")
        let failing = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in if stage == .beforeSave { throw AssignmentStorageFailure.save } })
        await #expect(throws: AssignmentStorageFailure.save) {
            try await failing.commit(command, expectedGeneration: before.ledger.generation, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == before)
        let readonly = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await readonly.commit(command, expectedGeneration: before.ledger.generation, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == before)
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw AssignmentStorageFailure.acknowledgement }
            })
        await #expect(throws: AssignmentStorageFailure.acknowledgement) {
            try await interrupted.commit(command, expectedGeneration: before.ledger.generation, at: fixture.instant)
        }
        let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let recovered = try await reopened.commit(
            command, expectedGeneration: before.ledger.generation, at: fixture.instant.addingTimeInterval(86_400))
        #expect(recovered.application.replayed)
        #expect(recovered.read.ledger.planning.allocations.count == 1)
        #expect(recovered.read.ledger.openings == before.ledger.openings)
        #expect(recovered.read.ledger.events == before.ledger.events)
        let changed = try assignment(fixture, read: before, goal: goal, amount: "90", identity: command.identity)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.commit(
                changed, expectedGeneration: recovered.read.ledger.generation, at: fixture.instant)
        }
        #expect(try await reopened.read(spaceID: fixture.space) == recovered.read)
    }

    @Test func shortageAndStaleReviewCannotPartiallyAssignCash() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let writer = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("assignment.store"), spaceID: fixture.space,
            localOwner: fixture.owner)
        let before = try await seed(fixture, writer: writer)
        let goal = try #require(before.ledger.planning.goals.first)
        let over = try assignment(fixture, read: before, goal: goal, amount: "501")
        await #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try await writer.commit(over, expectedGeneration: before.ledger.generation, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == before)
        let one = try assignment(fixture, read: before, goal: goal, amount: "100")
        let accepted = try await writer.commit(one, expectedGeneration: before.ledger.generation, at: fixture.instant)
        let stale = try assignment(fixture, read: before, goal: goal, amount: "100")
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.commit(stale, expectedGeneration: before.ledger.generation, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == accepted.read)
    }

    private func seed(
        _ fixture: NativeLedgerFixture, writer: SwiftDataLedgerRepository
    ) async throws -> FinancialEngineRead {
        let cash = try fixture.command(
            "cash", [.account(fixture.source), .unit(fixture.sourceUnit), .opening(fixture.sourceOpening)])
        let accepted = try await writer.commit(cash, expectedGeneration: .initial, at: fixture.instant)
        let target = try FundingTarget(
            metadata: fixture.source.metadata, name: "Trip",
            definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: target.metadata, target: .init(spaceID: fixture.space, id: target.id))
        return try await writer.commit(
            fixture.command("goal", [.fundingTarget(target), .goal(goal)]),
            expectedGeneration: accepted.read.ledger.generation, at: fixture.instant
        ).read
    }

    private func assignment(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, goal: SavingsGoal,
        amount: String, identity: CommandIdentity? = nil
    ) throws -> LedgerCommand {
        let allocation = try FundingAllocation(
            metadata: fixture.source.metadata, target: goal.target,
            assignment: .init(money: Money(amount, currency: .eur), source: .pool))
        let review = try ReceivedCashAssignment(
            basis: read.basis, cutoff: fixture.day, currency: .eur,
            allocation: allocation, timeZoneIdentifier: "UTC")
        return try fixture.command("assign-" + amount, [.receivedCashAssignment(review)], identity: identity)
    }
}
