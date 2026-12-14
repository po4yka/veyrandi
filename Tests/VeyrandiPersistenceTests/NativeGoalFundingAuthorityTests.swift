import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

enum ForgedFundingRead: CaseIterable, Sendable { case store, principal, access }

struct NativeGoalFundingAuthorityTests {
    @Test(arguments: ForgedFundingRead.allCases)
    func aReadBasisFromAnotherAuthorityCannotAssignCurrentCash(_ kind: ForgedFundingRead) async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let writer = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("funding.store"), spaceID: fixture.space, localOwner: fixture.owner,
            clock: Date.init)
        let setup = try fixture.command(
            "cash", [.account(fixture.source), .unit(fixture.sourceUnit), .opening(fixture.sourceOpening)])
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let cash = try await writer.commit(setup, expectedBasis: initialBasis, at: fixture.instant)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: Money("300", currency: .eur)))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: fixture.space, id: target.id))
        let intent = try fixture.command("goal", [.fundingTarget(target), .goal(goal)])
        let saved = try await writer.commit(
            intent, expectedBasis: cash.read.basis, at: fixture.instant)
        let actual = saved.read.basis
        let forged = try CalculationReadBasis(
            spaceID: actual.spaceID, principal: kind == .principal ? .init() : actual.principal,
            storeID: kind == .store ? UUID() : actual.storeID, storeGeneration: actual.storeGeneration,
            accessRevision: .init(
                spaceID: actual.spaceID, generation: kind == .access ? .init(99) : actual.accessRevision.generation))
        let allocation = try FundingAllocation(
            metadata: metadata, target: goal.target,
            assignment: .init(money: Money("100", currency: .eur), source: .pool))
        let review = try ReceivedCashAssignment(
            basis: forged, cutoff: fixture.day, currency: .eur, allocation: allocation, timeZoneIdentifier: "UTC")
        let command = try fixture.command("forged assignment", [.receivedCashAssignment(review)])
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.commit(command, expectedBasis: saved.read.basis, at: fixture.instant)
        }
        #expect(try await writer.read(spaceID: fixture.space) == saved.read)
    }
}
