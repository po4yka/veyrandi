import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeOverviewStoreTests {
    @Test func contentLayoutAndModeSurviveStoreReopen() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "overview.sqlite")
        let store = try SwiftDataOverviewStore(storeURL: url)
        let scope = NativeOverviewScope(ownerID: EntityID(), spaceID: SpaceID())
        let day = try FinancialDate(year: 2026, month: 10, day: 15)
        let period = try FinancialDateRange(start: day, end: day.adding(days: 3))
        let linked = UUID()
        let settlement = NativeTripSettlement(
            day: day, transfers: [try .init(from: 1, recipient: 0, amount: Money("12.5", currency: .eur))])
        let trip = try NativeOverviewTrip(
            definition: .init(name: "Synthetic trip", kind: .trip, dates: period, budget: Money("900", currency: .eur)),
            linkedEventIDs: [linked],
            extras: .init(
                travelCurrency: try Currency(code: "GEL"),
                sharing: .init(members: ["You", "Ana"], payers: [linked: 1], settlements: [settlement]),
                categoryPlan: [try .init(category: .init(), planned: Money("120.5", currency: .eur))]))
        let work = try NativeOverviewWorkInsight(
            name: "Synthetic laptop", cost: Money("100", currency: .eur), netPay: Money("1000", currency: .eur),
            paidHours: ExactDecimal("160"), period: period)
        let proposed = try NativeOverviewState(
            scope: scope, blocks: [.init(kind: .goals), .init(kind: .cashFlow, hidden: true)],
            cashFlowMode: .flow, trips: [trip], workInsight: work)
        let accepted = try await store.save(proposed, expectedRevision: .initial)
        let reopened = try SwiftDataOverviewStore(storeURL: url)
        #expect(try await reopened.read(scope: scope) == accepted)
        #expect(accepted.revision == Revision(1))
        #expect(accepted.trips == [trip])
        #expect(accepted.workInsight == work)
        #expect(accepted.blocks == proposed.blocks)
        #expect(accepted.cashFlowMode == .flow)
    }

    @Test func independentPeopleAndSpacesNeverShareContent() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = try SwiftDataOverviewStore(storeURL: directory.appending(path: "overview.sqlite"))
        let scope = NativeOverviewScope(ownerID: EntityID(), spaceID: SpaceID())
        _ = try await store.save(.init(scope: scope, blocks: []), expectedRevision: .initial)
        for other in [
            NativeOverviewScope(ownerID: scope.ownerID, spaceID: SpaceID()),
            NativeOverviewScope(ownerID: EntityID(), spaceID: scope.spaceID),
        ] {
            #expect(try await store.read(scope: other) == NativeOverviewState(scope: other))
        }
        #expect(try await store.read(scope: scope).blocks.isEmpty)
    }

    @Test func staleAndReadOnlySavesLeaveAcceptedStateIntact() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "overview.sqlite")
        let writer = try SwiftDataOverviewStore(storeURL: url)
        let scope = NativeOverviewScope(ownerID: EntityID(), spaceID: SpaceID())
        let stale = try await writer.read(scope: scope)
        let accepted = try await writer.save(stale.replacing(blocks: []), expectedRevision: stale.revision)
        await #expect(throws: DomainValidationError.conflict) {
            try await writer.save(stale, expectedRevision: stale.revision)
        }
        let readOnly = try SwiftDataOverviewStore(storeURL: url, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await readOnly.save(accepted.replacing(cashFlowMode: .flow), expectedRevision: accepted.revision)
        }
        #expect(try await writer.read(scope: scope) == accepted)
    }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
