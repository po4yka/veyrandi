import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeGoalFundingClockTests {
    @Test func invalidReviewTimeZoneIsRejected() throws {
        let fixture = try NativeLedgerFixture()
        let owner = fixture.owner
        let basis = try CalculationReadBasis(
            spaceID: fixture.space, principal: owner.id, storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: fixture.space, generation: .initial))
        let allocation = try FundingAllocation(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            target: .init(spaceID: fixture.space, id: .init()), assignment: .init(money: Money("100", currency: .eur)))
        #expect(throws: DomainValidationError.invalidValue("funding financial timezone")) {
            try ReceivedCashAssignment(
                basis: basis, cutoff: fixture.day, currency: .eur, allocation: allocation,
                timeZoneIdentifier: "Unknown/Nowhere")
        }
    }

    @Test func midnightRequiresFreshCashReviewWithoutChangingAcceptedBook() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let writer = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("funding.store"), spaceID: fixture.space, localOwner: fixture.owner,
            clock: Date.init)
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let cash = try await writer.commit(fixture.setup(), expectedBasis: initialBasis, at: fixture.instant)
        let target = try FundingTarget(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant), name: "Trip",
            definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: target.metadata, target: .init(spaceID: fixture.space, id: target.id))
        let intent = try fixture.command("goal", [.fundingTarget(target), .goal(goal)])
        let saved = try await writer.commit(
            intent, expectedBasis: cash.read.basis, at: fixture.instant)
        let allocation = try FundingAllocation(
            metadata: target.metadata, target: goal.target, assignment: .init(money: Money("100", currency: .eur)))
        let review = try ReceivedCashAssignment(
            basis: saved.read.basis, cutoff: fixture.day, currency: .eur, allocation: allocation,
            timeZoneIdentifier: "UTC")
        let command = try fixture.command("assign", [.receivedCashAssignment(review)])
        await #expect(throws: DomainValidationError.invalidState("funding assignment review date changed")) {
            try await writer.commit(
                command, expectedBasis: saved.read.basis,
                at: fixture.instant.addingTimeInterval(86_400))
        }
        #expect(try await writer.read(spaceID: fixture.space) == saved.read)
    }
}
