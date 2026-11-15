import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A plan against the stored example book: its subscriptions in a scenario, and a release after a reopened store.
struct NativePlanSampleBookTests {
    private struct Store {
        let root: URL
        let space: SpaceID
        let device: UUID
        let owner: LocalIdentity
        let sample: NativeOverviewSampleDataset
        let repository: SwiftDataLedgerRepository

        init() async throws {
            root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            space = SpaceID()
            device = UUID()
            owner = try LocalIdentity(id: .init(), displayName: "Synthetic owner")
            let url = root.appending(path: "ledger.sqlite")
            repository = try SwiftDataLedgerRepository(storeURL: url, spaceID: space, localOwner: owner)
            let overview = try SwiftDataOverviewStore(storeURL: root.appending(path: "overview.sqlite"))
            sample = try NativeOverviewSampleDataset(
                scope: .init(ownerID: owner.id, spaceID: space), deviceID: device)
            _ = try await sample.seed(repository: repository, overviewStore: overview)
        }

        func reopened() throws -> SwiftDataLedgerRepository {
            try SwiftDataLedgerRepository(
                storeURL: root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner)
        }

        func plan(stages: [NativePlanStage] = []) -> NativePlan {
            NativePlan(
                name: "Move", kind: .relocation, status: .active, stages: stages, createdAt: sample.referenceInstant,
                updatedAt: sample.referenceInstant)
        }
    }

    /// Music 9.99 on 28 September, storage 2.99 on 3 October and the domain 23.91 on 7 October fall in one month.
    @Test func aScenarioCountsEachSubscriptionPaymentOnce() async throws {
        let store = try await Store()
        defer { try? FileManager.default.removeItem(at: store.root) }
        let plan = store.plan()
        let result = try await NativePlanScenarioRun.evaluate(
            .init(name: "Next month", horizonMonths: 1, floor: Money("0", currency: .eur)), plan: plan, plans: [plan],
            read: store.repository.read(spaceID: store.space),
            market: .init(
                cutoff: store.sample.referenceDate, rates: store.sample.manualRates().map(\.basis), reporting: .eur))
        #expect(result.complete)
        #expect(try result.start.subtracting(result.end) == Money("36.89", currency: .eur))
        #expect(result.points.map(\.id) == result.points.map(\.date))
    }

    @Test func aReleaseKeepsItsReviewAfterTheStoreReopens() async throws {
        let store = try await Store()
        defer { try? FileManager.default.removeItem(at: store.root) }
        let plan = store.plan()
        let (instant, day) = (store.sample.referenceInstant, store.sample.referenceDate)
        let context = NativePlanFundingContext(
            cutoff: day, timeZoneIdentifier: "UTC", deviceID: store.device, at: instant)
        let first = try await store.repository.read(spaceID: store.space)
        let owner = try #require(
            try NativePlanFundingPreparation.owner(plan, read: first, deviceID: store.device, at: instant))
        let owned = try await store.repository.commit(owner, expectedBasis: first.basis, at: instant).read
        let assigned = try NativePlanFundingPreparation.assign(
            plan, amount: Money("100", currency: .eur), source: .pool, read: owned, context: context)
        let funded = try await store.repository.commit(
            assigned.command, expectedBasis: assigned.expectedBasis, at: instant
        ).read
        let released = try NativePlanFundingPreparation.release(
            plan, amount: Money("40", currency: .eur), read: funded, context: context)
        _ = try await store.repository.commit(released.command, expectedBasis: released.expectedBasis, at: instant)

        let read = try await store.reopened().read(spaceID: store.space)
        #expect(read.ledger.planning.uses.map(\.money) == [try Money("40", currency: .eur)])
        #expect(
            try NativePlanFundingPreparation.held(plan, currency: .eur, read: read, cutoff: day)
                == Money("60", currency: .eur))
        #expect(read.ledger.journal.contains { $0.command.identity == released.command.identity })
    }
}
