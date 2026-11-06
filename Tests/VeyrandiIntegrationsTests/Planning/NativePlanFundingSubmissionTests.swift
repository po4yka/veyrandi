import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

/// The first assignment to a plan creates its funding owner and then reserves cash, through the real stores.
@MainActor
struct NativePlanFundingSubmissionTests {
    @Test func theFirstAssignmentCreatesTheOwnerAndReservesCash() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let session = fixture.session
        let plan = NativePlan(
            name: "Move", kind: .relocation, status: .active, createdAt: fixture.instant, updatedAt: fixture.instant)

        let first = try #require(session.financialRead)
        let owner = try #require(
            try NativePlanFundingPreparation.owner(plan, read: first, deviceID: fixture.device, at: fixture.instant))
        let ownerSaved = await session.commit(owner, expectedBasis: first.basis, at: fixture.instant)
        #expect(ownerSaved, "Owner failure: \(String(describing: session.failure))")

        let read = try #require(session.financialRead)
        let prepared = try NativePlanFundingPreparation.assign(
            plan, amount: Money("100", currency: .eur), source: .pool, read: read,
            context: .init(
                cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant))
        let assigned = await session.commit(
            prepared.command, expectedBasis: prepared.expectedBasis, at: fixture.instant)
        #expect(assigned, "Assignment failure: \(String(describing: session.failure))")
        let allocations = try #require(session.financialRead).ledger.planning.allocations
        #expect(allocations.count == 1)
    }

    /// The example book has a fixed day. An assignment saves on that day, even before the seed instant in UTC,
    /// and the ledger refuses the clock of a later day.
    @Test func anAssignmentOnTheExampleBookUsesItsFixedDay() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let space = SpaceID(), device = UUID()
        let owner = try LocalIdentity(id: .init(), displayName: "Synthetic owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner)
        let overview = try SwiftDataOverviewStore(storeURL: root.appending(path: "overview.sqlite"))
        let sample = try NativeOverviewSampleDataset(scope: .init(ownerID: owner.id, spaceID: space), deviceID: device)
        _ = try await sample.seed(repository: repository, overviewStore: overview)

        let zone = try #require(TimeZone(identifier: "Asia/Tokyo"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let day = sample.referenceDate
        let noon = try #require(
            calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)))
        #expect(noon < sample.referenceInstant)

        let plan = NativePlan(name: "Move", kind: .relocation, status: .active, createdAt: noon, updatedAt: noon)
        let first = try await repository.read(spaceID: space)
        let command = try #require(
            try NativePlanFundingPreparation.owner(plan, read: first, deviceID: device, at: noon))
        let read = try await repository.commit(command, expectedBasis: first.basis, at: noon).read
        let amount = try Money("100", currency: .eur)

        #expect(throws: DomainValidationError.self) {
            try NativePlanFundingPreparation.assign(
                plan, amount: amount, source: .pool, read: read,
                context: .init(
                    cutoff: day, timeZoneIdentifier: zone.identifier, deviceID: device,
                    at: noon.addingTimeInterval(86_400)))
        }
        let prepared = try NativePlanFundingPreparation.assign(
            plan, amount: amount, source: .pool, read: read,
            context: .init(cutoff: day, timeZoneIdentifier: zone.identifier, deviceID: device, at: noon))
        let saved = try await repository.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: noon)
        #expect(saved.read.ledger.planning.allocations.contains { $0.target.id == plan.fundingTarget })
    }
}
