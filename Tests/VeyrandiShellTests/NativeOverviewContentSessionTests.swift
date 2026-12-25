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

    @Test func aCancelledReadKeepsTheAcceptedContentWithNoFailure() async throws {
        let fixture = try OverviewContentSessionFixture()
        let session = NativeOverviewContentSession(store: OverviewContentTestStore(), scope: fixture.scope)
        await session.load()
        let accepted = try #require(session.value)
        let read = Task { await session.load() }
        read.cancel()
        await read.value
        #expect(session.value == accepted)
        #expect(!session.failed)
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

extension NativeOverviewContentSessionTests {
    @Test func batchTripMovesARecordInOneSaveAndAFailureChangesNothing() async throws {
        let fixture = try OverviewContentSessionFixture(), store = OverviewContentTestStore()
        let session = NativeOverviewContentSession(store: store, scope: fixture.scope)
        await session.load()
        let read = try fixture.acceptedExpense()
        let record = try #require(read.ledger.events.first).id.rawValue
        let other = try NativeOverviewTrip(definition: fixture.trip.definition)
        let linked = try fixture.trip.with(linkedEventIDs: [record])
        #expect(await session.saveTrip(linked, read: read))
        #expect(await session.saveTrip(other, read: read))
        let before = try #require(session.value)
        await store.setFailure(true)
        #expect(await session.assign(records: [record], to: other.id, read: read) == false)
        #expect(session.value == before)
        await store.setFailure(false)
        #expect(await session.assign(records: [record], to: other.id, read: read))
        #expect(session.value?.trips.first { $0.id == fixture.trip.id }?.linkedEventIDs == [])
        #expect(session.value?.trips.first { $0.id == other.id }?.linkedEventIDs == [record])
        #expect(await session.assign(records: [record], to: nil, read: read))
        #expect(session.value?.trips.allSatisfy(\.linkedEventIDs.isEmpty) == true)
        #expect(await session.assign(records: [UUID()], to: other.id, read: read) == false)
    }

    @Test func batchTripLeavesARecordOfAClosedTripInPlace() async throws {
        let fixture = try OverviewContentSessionFixture(), store = OverviewContentTestStore()
        let session = NativeOverviewContentSession(store: store, scope: fixture.scope)
        await session.load()
        let read = try fixture.acceptedExpense()
        let record = try #require(read.ledger.events.first).id.rawValue
        let closed = try NativeOverviewTrip(
            definition: fixture.trip.definition, linkedEventIDs: [record], isClosed: true)
        let open = try NativeOverviewTrip(definition: fixture.trip.definition)
        #expect(await session.saveTrip(closed, read: read))
        #expect(await session.saveTrip(open, read: read))
        #expect(session.recordsInClosedTrips == [record])
        #expect(await session.assign(records: [record], to: open.id, read: read))
        #expect(session.value?.trips.first { $0.id == closed.id }?.linkedEventIDs == [record])
        #expect(session.value?.trips.first { $0.id == open.id }?.linkedEventIDs == [])
        #expect(await session.assign(records: [record], to: nil, read: read))
        #expect(session.value?.trips.first { $0.id == closed.id }?.linkedEventIDs == [record])
    }

    @Test func retainedUnavailableTripLinkDoesNotBlockMetadataEdits() async throws {
        let fixture = try OverviewContentSessionFixture(), store = OverviewContentTestStore()
        let read = try fixture.acceptedExpense()
        let event = try #require(read.ledger.events.first)
        let trip = try NativeOverviewTrip(
            definition: fixture.trip.definition, linkedEventIDs: [event.id.rawValue])
        let session = NativeOverviewContentSession(store: store, scope: fixture.scope)
        await session.load()
        #expect(await session.saveTrip(trip, read: read))
        let initialProjection = try NativeOverviewTripProjection.calculate(
            trip: trip, read: read, today: event.dates.financialDate)
        let expectedExpense = try Money("10", currency: .eur)
        #expect(initialProjection.spent?.money == expectedExpense)
        let firstRevision = try #require(session.value?.revision)
        let instant = event.metadata.createdAt.addingTimeInterval(1)
        let removal = try NativeRecordActions.trash(
            [.init(spaceID: fixture.scope.spaceID, id: event.id)], book: read.ledger,
            deviceID: UUID(), operationID: UUID(), at: instant)
        let book = try read.ledger.applying(removal, at: instant).book
        let removedRead = try fixture.read(book: book)
        let edited = try NativeOverviewTrip(
            id: trip.id,
            definition: .init(
                name: "Changed synthetic trip", dates: trip.definition.dates,
                budget: Money("600", currency: .eur)),
            linkedEventIDs: trip.linkedEventIDs, isClosed: true)

        #expect(await session.saveTrip(edited, read: removedRead, expectedRevision: firstRevision))
        #expect(session.value?.trips == [edited])
        let projection = try NativeOverviewTripProjection.calculate(
            trip: edited, read: removedRead, today: event.dates.financialDate)
        #expect(projection.spent == nil)
        #expect(projection.unavailableEventIDs == trip.linkedEventIDs)
        let reopened = try NativeOverviewTrip(
            id: edited.id, definition: edited.definition, linkedEventIDs: edited.linkedEventIDs)
        #expect(
            await session.saveTrip(
                reopened, read: removedRead, expectedRevision: try #require(session.value?.revision)))
        let accepted = try #require(session.value)
        #expect(accepted.trips == [reopened])
        let invalid = try NativeOverviewTrip(
            id: trip.id, definition: edited.definition, linkedEventIDs: trip.linkedEventIDs.union([UUID()]))
        #expect(await session.saveTrip(invalid, read: removedRead, expectedRevision: accepted.revision) == false)
        #expect(session.value == accepted)
        #expect(session.failed)
        #expect(await session.saveTrip(edited, read: removedRead, expectedRevision: firstRevision) == false)
        #expect(session.value == accepted)
        #expect(removedRead.ledger == book)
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
            cost: .price(name: "Synthetic laptop", amount: Money("100", currency: .eur)),
            earnings: .entered(netPay: Money("1000", currency: .eur), paidHours: ExactDecimal("160")), period: period)
        trip = try .init(
            definition: .init(name: "Synthetic trip", dates: period, budget: Money("500", currency: .eur)))
        read = try .init(
            ledger: LedgerBook(spaceID: scope.spaceID),
            basis: .init(
                spaceID: scope.spaceID, principal: scope.ownerID, storeID: UUID(), storeGeneration: .initial,
                accessRevision: .init(spaceID: scope.spaceID, generation: .initial)))
    }
}

private extension OverviewContentSessionFixture {
    func acceptedExpense() throws -> FinancialEngineRead {
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let metadata = try RecordMetadata(spaceID: scope.spaceID, createdAt: instant)
        let account = try Account(metadata: metadata, name: "Synthetic source", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: scope.spaceID, id: account.id), currency: .eur)
        let day = trip.definition.dates.start
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100", currency: .eur), date: day)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("10", currency: .eur))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: scope.spaceID, id: component.id), unit: unit,
            amount: Money("-10", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic-retained-trip-source"),
            operations: [.account(account), .unit(unit), .opening(opening), .event(event)],
            authorDeviceID: UUID(), detailedHistory: false)
        return try read(book: read.ledger.applying(command, at: instant).book)
    }

    func read(book: LedgerBook) throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: scope.spaceID, principal: scope.ownerID, storeID: read.basis.storeID,
                storeGeneration: book.generation, accessRevision: read.basis.accessRevision))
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
