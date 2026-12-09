import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable native savings goals")
struct NativeGoalRepositoryTests {
    @Test("A shared goal target survives correction and reopen without a cash effect")
    func goalOwnerSurvivesCorrection() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("goal.store")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initialBasis = try await repository.read(spaceID: fixture.space).basis
        let setup = try await repository.commit(fixture.setup(), expectedBasis: initialBasis, at: fixture.instant)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: fixture.space, id: target.id))
        let create = try fixture.command("goal-create", [.fundingTarget(target), .goal(goal)], detailed: true)
        let saved = try await repository.commit(
            create, expectedBasis: setup.read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read == saved.read)
        #expect(read.ledger.planning.goals == [goal])
        #expect(read.ledger.planning.targets == [target])
        #expect(read.ledger.events == setup.read.ledger.events)
        #expect(read.ledger.openings == setup.read.ledger.openings)
        let corrected = try FundingTarget(
            id: target.id, metadata: target.metadata, name: target.name,
            definition: .init(purpose: .goal, target: Money("400", currency: .eur)))
        let edit = try fixture.command(
            "goal-target-correct", [.fundingTarget(corrected)],
            identity: .init(
                payloadDigest: "goal-target-correct",
                expectedRevisions: [
                    .init(target: .fundingTarget(.init(spaceID: fixture.space, id: target.id)), revision: .initial)
                ]), detailed: true)
        let accepted = try await reopened.commit(
            edit, expectedBasis: read.basis, at: fixture.instant.addingTimeInterval(1))
        let final = try await repository.read(spaceID: fixture.space)
        #expect(final == accepted.read)
        #expect(final.ledger.planning.goals == [goal])
        let actual = try #require(final.ledger.planning.targets.first)
        let fourHundred = try Money("400", currency: .eur)
        #expect(actual.definition.target == fourHundred)
        #expect(actual.metadata.revision == Revision(1))
        #expect(final.ledger.revisions.last?.detailedChange != nil)
        let replay = try await reopened.commit(
            edit, expectedBasis: read.basis, at: fixture.instant.addingTimeInterval(2))
        #expect(replay.application.replayed)
        #expect(replay.read == final)
    }
}
