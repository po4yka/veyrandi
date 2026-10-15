import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeOverviewContentSessionTests {
    @Test func failedWriteKeepsAcceptedContentAndRetrySavesTheSameInputs() async throws {
        let fixture = try OverviewContentSessionFixture()
        let store = OverviewContentTestStore()
        let session = NativeOverviewContentSession(store: store, scope: fixture.scope)
        #expect(await session.saveWorkInsight(fixture.work) == false)
        await session.load()
        let original = session.value
        await store.setFailure(true)
        #expect(await session.saveWorkInsight(fixture.work) == false)
        #expect(session.value == original)
        #expect(session.failed)
        await store.setFailure(false)
        #expect(await session.saveWorkInsight(fixture.work))
        #expect(session.value?.workInsight == fixture.work)
        #expect(!session.failed)
        #expect(await session.saveWorkInsight(nil))
        #expect(session.value?.workInsight == nil)
    }

    @Test func aStaleSessionCannotOverwriteNewerLayout() async throws {
        let fixture = try OverviewContentSessionFixture(), store = OverviewContentTestStore()
        let first = NativeOverviewContentSession(store: store, scope: fixture.scope)
        let second = NativeOverviewContentSession(store: store, scope: fixture.scope)
        await first.load(); await second.load()
        #expect(await first.saveLayout(blocks: [], mode: .flow, expectedRevision: .initial))
        #expect(await second.saveWorkInsight(fixture.work) == false)
        #expect(second.value?.workInsight == nil)
        await second.load()
        #expect(second.value?.blocks.isEmpty == true)
        #expect(await second.saveWorkInsight(fixture.work))
        #expect(second.value?.cashFlowMode == .flow)
        #expect(second.value?.blocks.isEmpty == true)
        let accepted = second.value
        #expect(
            await second.saveLayout(
                blocks: NativeOverviewState.defaultBlocks, mode: .overTime, expectedRevision: .initial) == false)
        #expect(await second.saveWorkInsight(nil, expectedRevision: .initial) == false)
        #expect(second.value == accepted)
    }

    @Test func staleDeleteAndFailedDeleteKeepTheAcceptedTrip() async throws {
        let fixture = try OverviewContentSessionFixture(), store = OverviewContentTestStore()
        let session = NativeOverviewContentSession(store: store, scope: fixture.scope)
        await session.load()
        #expect(await session.saveTrip(fixture.trip, read: fixture.read))
        let dialogRevision = try #require(session.value?.revision)
        let changed = try NativeOverviewTrip(
            id: fixture.trip.id, definition: fixture.trip.definition, isClosed: true)
        #expect(await session.saveTrip(changed, read: fixture.read, expectedRevision: dialogRevision))
        let accepted = try #require(session.value)
        #expect(await session.removeTrip(id: changed.id, expectedRevision: dialogRevision) == false)
        #expect(session.value == accepted)
        #expect(session.failed)
        await store.setFailure(true)
        #expect(await session.removeTrip(id: changed.id, expectedRevision: accepted.revision) == false)
        #expect(session.value == accepted)
        await store.setFailure(false)
        #expect(await session.removeTrip(id: changed.id, expectedRevision: accepted.revision))
        #expect(session.value?.trips.isEmpty == true)
        #expect(!session.failed)
    }

    @Test func contextLifecycleChecksTheAcceptedScopeAndUnknownEvents() async throws {
        let fixture = try OverviewContentSessionFixture(), store = OverviewContentTestStore()
        let session = NativeOverviewContentSession(store: store, scope: fixture.scope)
        await session.load()
        #expect(await session.saveTrip(fixture.trip, read: fixture.read))
        #expect(session.beginEntry(tripID: fixture.trip.id))
        #expect(session.pendingTripID == fixture.trip.id)
        session.clearPendingEntry()
        #expect(session.pendingTripID == nil)
        let invalid = try NativeOverviewTrip(definition: fixture.trip.definition, linkedEventIDs: [UUID()])
        #expect(await session.saveTrip(invalid, read: fixture.read) == false)
        #expect(session.value?.trips == [fixture.trip])
        let removalRevision = try #require(session.value?.revision)
        #expect(await session.removeTrip(id: UUID(), expectedRevision: removalRevision) == false)
        #expect(await session.removeTrip(id: fixture.trip.id, expectedRevision: removalRevision))
        #expect(session.value?.trips.isEmpty == true)
        #expect(!session.beginEntry(tripID: fixture.trip.id))
    }
}

struct OverviewContentSessionFixture {
    let scope = NativeOverviewScope(ownerID: EntityID(), spaceID: SpaceID())
    let work: NativeOverviewWorkInsight
    let trip: NativeOverviewTrip
    let read: FinancialEngineRead
    init() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 15)
        let period = try FinancialDateRange(start: day, end: day)
        work = try .init(
            name: "Synthetic laptop", cost: Money("100", currency: .eur), netPay: Money("1000", currency: .eur),
            paidHours: ExactDecimal("160"), period: period)
        trip = try .init(
            definition: .init(name: "Synthetic trip", kind: .trip, dates: period, budget: Money("500", currency: .eur)))
        read = try .init(
            ledger: LedgerBook(spaceID: scope.spaceID),
            basis: .init(
                spaceID: scope.spaceID, principal: scope.ownerID, storeID: UUID(), storeGeneration: .initial,
                accessRevision: .init(spaceID: scope.spaceID, generation: .initial)))
    }
}

actor OverviewContentTestStore: NativeOverviewStore {
    private var states: [NativeOverviewScope: NativeOverviewState] = [:]
    private var failing = false
    func setFailure(_ value: Bool) { failing = value }
    func read(scope: NativeOverviewScope) throws -> NativeOverviewState { try states[scope] ?? .init(scope: scope) }
    func save(_ value: NativeOverviewState, expectedRevision: Revision) throws -> NativeOverviewState {
        guard !failing else { throw DomainValidationError.invalidState("test unavailable storage") }
        guard try read(scope: value.scope).revision == expectedRevision else { throw DomainValidationError.conflict }
        let accepted = try value.replacing(revision: expectedRevision.advanced())
        states[value.scope] = accepted
        return accepted
    }
}
