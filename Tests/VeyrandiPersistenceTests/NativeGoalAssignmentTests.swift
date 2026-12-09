import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeGoalAssignmentTests {
    @Test func explicitReceivedCashAssignmentSurvivesReopenWithoutMovingCash() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("funding.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let setup = try fixture.command(
            "cash", [.account(fixture.source), .unit(fixture.sourceUnit), .opening(fixture.sourceOpening)])
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let cash = try await writer.commit(setup, expectedBasis: initialBasis, at: fixture.instant)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: fixture.space, id: target.id))
        let shared = try SavingsGoal(metadata: metadata, target: goal.target)
        let intent = try fixture.command("goal", [.fundingTarget(target), .goal(goal), .goal(shared)])
        let saved = try await writer.commit(
            intent, expectedBasis: cash.read.basis, at: fixture.instant)
        let allocation = try FundingAllocation(
            metadata: metadata, target: goal.target,
            assignment: .init(
                money: Money("100", currency: .eur),
                source: .accountUnit(.init(spaceID: fixture.space, id: fixture.sourceUnit.id))))
        let review = try ReceivedCashAssignment(
            basis: saved.read.basis, cutoff: fixture.day, currency: .eur, allocation: allocation,
            timeZoneIdentifier: "UTC")
        let command = try fixture.command("assign", [.receivedCashAssignment(review)], detailed: true)
        let accepted = try await writer.commit(
            command, expectedBasis: saved.read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read == accepted.read)
        #expect(read.ledger.planning.allocations == [allocation])
        #expect(read.ledger.events == cash.read.ledger.events)
        #expect(read.ledger.openings == cash.read.ledger.openings)
        let result = try NativeGoalAnalysis.evaluate(goalID: goal.id, read: read, cutoff: fixture.day, rates: [])
        let progress = try #require(result.progress.value)
        let hundred = try ExactRational(ExactDecimal("100"))
        let twoHundred = try ExactRational(ExactDecimal("200"))
        let fourHundred = try Money("400", currency: .eur)
        #expect(result.progress.coverage == .complete)
        #expect(progress.funded.value == hundred)
        #expect(progress.needed?.value == twoHundred)
        #expect(result.funding.unassigned == fourHundred)
        let sameTarget = try NativeGoalAnalysis.evaluate(goalID: shared.id, read: read, cutoff: fixture.day, rates: [])
        #expect(sameTarget.progress.value?.funded.value == hundred)
        #expect(sameTarget.funding.unassigned == fourHundred)
        #expect(sameTarget.funding.assigned == result.funding.assigned)
        let nextGeneration = try saved.read.ledger.generation.advanced()
        #expect(read.ledger.generation == nextGeneration)
        let replay = try await reopened.commit(
            command, expectedBasis: saved.read.basis, at: fixture.instant.addingTimeInterval(86_400))
        #expect(replay.application.replayed)
        #expect(replay.read == read)
        let correction = try FundingTarget(
            id: target.id, metadata: target.metadata, name: target.name,
            definition: .init(purpose: .goal, target: Money("400", currency: .eur)))
        let correctedCommand = try fixture.command(
            "target400", [.fundingTarget(correction)],
            identity: .init(
                payloadDigest: "target400",
                expectedRevisions: [.init(target: .fundingTarget(goal.target), revision: target.metadata.revision)]))
        let corrected = try await reopened.commit(
            correctedCommand, expectedBasis: read.basis, at: fixture.instant)
        #expect(corrected.read.ledger.planning.allocations == read.ledger.planning.allocations)
        #expect(corrected.read.ledger.planning.goals == read.ledger.planning.goals)
        let updated = try NativeGoalAnalysis.evaluate(
            goalID: goal.id, read: corrected.read, cutoff: fixture.day, rates: [])
        let threeHundred = try ExactRational(ExactDecimal("300"))
        #expect(updated.progress.value?.funded.value == hundred)
        #expect(updated.progress.value?.needed?.value == threeHundred)
        #expect(updated.funding.unassigned == fourHundred)
    }
}
