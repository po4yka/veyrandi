import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

private enum GoalAcknowledgement: Error { case lost }

struct NativeGoalRecoveryTests {
    @Test func lostAcknowledgementKeepsOneSharedTargetAndOriginalReceipt() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("goal.store")
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let target = try FundingTarget(
            metadata: metadata, name: "Shared trip",
            definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let reference = ScopedReference(spaceID: fixture.space, id: target.id)
        let first = try SavingsGoal(metadata: metadata, target: reference)
        let second = try SavingsGoal(metadata: metadata, target: reference)
        let command = try fixture.command("shared-goals", [.fundingTarget(target), .goal(first), .goal(second)])
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { stage in
                if stage == .afterSaveBeforeAcknowledgement { throw GoalAcknowledgement.lost }
            }, clock: Date.init)
        let initialBasis = try await interrupted.read(spaceID: fixture.space).basis
        await #expect(throws: GoalAcknowledgement.self) {
            try await interrupted.commit(command, expectedBasis: initialBasis, at: fixture.instant)
        }
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let accepted = try await reopened.commit(
            command, expectedBasis: initialBasis, at: fixture.instant.addingTimeInterval(1))
        #expect(accepted.application.replayed)
        #expect(accepted.read.ledger.planning.targets == [target])
        #expect(accepted.read.ledger.planning.goals == [first, second])
        #expect(accepted.read.ledger.planning.goals.allSatisfy { $0.target == reference })
        #expect(accepted.read.ledger.journal.count == 1)
        #expect(accepted.read.ledger.events.isEmpty)
        let changed = try fixture.command("changed", [.goal(first)], identity: command.identity)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.commit(changed, expectedBasis: accepted.read.basis, at: fixture.instant)
        }
        #expect(try await reopened.read(spaceID: fixture.space) == accepted.read)
    }

    @Test func readOnlyAndStaleTargetCannotPartiallyChangeAcceptedGoals() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("goal.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await writer.read(spaceID: fixture.space)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: fixture.space, id: target.id))
        let create = try fixture.command("create", [.fundingTarget(target), .goal(goal)])
        let blocked = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false, clock: Date.init
        )
        await #expect(throws: (any Error).self) {
            try await blocked.commit(create, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == before)
        let saved = try await writer.commit(create, expectedBasis: before.basis, at: fixture.instant)
        let wrongRevision = try fixture.command(
            "stale-target", [.fundingTarget(target)],
            identity: .init(
                payloadDigest: "stale-target",
                expectedRevisions: [
                    .init(target: .fundingTarget(.init(spaceID: fixture.space, id: target.id)), revision: .init(99))
                ]))
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.commit(
                wrongRevision, expectedBasis: saved.read.basis, at: fixture.instant)
        }
        let noTarget = try SavingsGoal(metadata: metadata, target: .init(spaceID: fixture.space, id: .init()))
        let invalid = try fixture.command("dangling-goal", [.goal(noTarget)])
        await #expect(throws: DomainValidationError.missingReference("goal funding target")) {
            try await writer.commit(invalid, expectedBasis: saved.read.basis, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == saved.read)
    }
}
