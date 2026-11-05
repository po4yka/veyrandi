public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Publishes only durable accepted Overview content. Forms retain their own drafts after rejection.
@MainActor @Observable
public final class NativeOverviewContentSession {
    public let scope: NativeOverviewScope
    public private(set) var value: NativeOverviewState?
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failed = false
    public private(set) var pendingTripID: UUID?
    private let store: any NativeOverviewStore

    public init(store: any NativeOverviewStore, scope: NativeOverviewScope) { self.store = store; self.scope = scope }

    public func beginEntry(tripID: UUID) -> Bool {
        guard value?.trips.contains(where: { $0.id == tripID && !$0.isClosed }) == true else { return false }
        pendingTripID = tripID; return true
    }

    public func clearPendingEntry() { pendingTripID = nil }

    public func load() async {
        guard !isLoading, !isSaving else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let accepted = try await store.read(scope: scope)
            try Task.checkCancellation()
            guard accepted.scope == scope else { throw DomainValidationError.scopeMismatch }
            value = accepted; failed = false
        } catch { failed = true }
    }

    @discardableResult
    public func saveLayout(
        blocks: [DashboardBlock], mode: NativeOverviewCashFlowMode, expectedRevision: Revision
    ) async -> Bool {
        guard let value else { return false }
        guard value.revision == expectedRevision else { failed = true; return false }
        do { return await save(try value.replacing(blocks: blocks, cashFlowMode: mode)) } catch {
            failed = true; return false
        }
    }

    @discardableResult
    public func saveTrip(
        _ trip: NativeOverviewTrip, read: FinancialEngineRead, expectedRevision: Revision? = nil
    ) async -> Bool {
        guard let value else { return false }
        guard expectedRevision == nil || value.revision == expectedRevision else { failed = true; return false }
        do {
            let retained = value.trips.first(where: { $0.id == trip.id })?.linkedEventIDs ?? []
            let newlyLinked = try trip.with(linkedEventIDs: trip.linkedEventIDs.subtracting(retained))
            try newlyLinked.requireValidLinks(in: read, scope: scope)
            var trips = value.trips
            if let index = trips.firstIndex(where: { $0.id == trip.id }) {
                trips[index] = trip
            } else {
                trips.append(trip)
            }
            return await save(try value.replacing(trips: trips))
        } catch { failed = true; return false }
    }

    @discardableResult
    public func removeTrip(id: UUID, expectedRevision: Revision) async -> Bool {
        guard let value, value.trips.contains(where: { $0.id == id }) else { return false }
        guard value.revision == expectedRevision else { failed = true; return false }
        do { return await save(try value.replacing(trips: value.trips.filter { $0.id != id })) } catch {
            failed = true; return false
        }
    }

    @discardableResult
    public func saveWorkInsight(_ work: NativeOverviewWorkInsight?, expectedRevision: Revision? = nil) async -> Bool {
        guard let value else { return false }
        guard expectedRevision == nil || value.revision == expectedRevision else { failed = true; return false }
        do { return await save(try value.replacing(workInsight: work)) } catch { failed = true; return false }
    }

    /// The records of closed trips. A batch change leaves them where they are.
    public var recordsInClosedTrips: Set<UUID> {
        value?.trips.filter(\.isClosed).reduce(into: []) { $0.formUnion($1.linkedEventIDs) } ?? []
    }

    /// Links `records` to one trip, or to none, in one save. A record keeps one trip.
    public func assign(records selected: Set<UUID>, to tripID: UUID?, read: FinancialEngineRead) async -> Bool {
        guard let value else { return false }
        let records = selected.subtracting(recordsInClosedTrips)
        do {
            let trips = try value.trips.map { trip in
                guard trip.id == tripID else {
                    return try trip.with(linkedEventIDs: trip.linkedEventIDs.subtracting(records))
                }
                let links = try trip.with(linkedEventIDs: records.subtracting(trip.linkedEventIDs))
                try links.requireValidLinks(in: read, scope: scope)
                return try trip.with(linkedEventIDs: trip.linkedEventIDs.union(records))
            }
            return await save(try value.replacing(trips: trips))
        } catch { failed = true; return false }
    }

    /// Accept only the identity of a record proved by the current accepted command receipt.
    public func linkAcceptedEntry(_ draft: NativeEntryDraft, read: FinancialEngineRead) async -> Bool {
        guard let tripID = draft.overviewTripID, let value,
            let trip = value.trips.first(where: { $0.id == tripID }), let prepared = draft.prepared,
            read.ledger.journal.contains(where: { $0.command == prepared.command }),
            read.ledger.events.contains(where: { $0.id == draft.eventID && $0.metadata.state.isActive })
        else { return false }
        if trip.linkedEventIDs.contains(draft.eventID.rawValue) { return (try? scope.require(read)) != nil }
        do {
            let proposed = try trip.with(linkedEventIDs: trip.linkedEventIDs.union([draft.eventID.rawValue]))
            return await saveTrip(proposed, read: read)
        } catch { failed = true; return false }
    }

    private func save(_ proposed: NativeOverviewState) async -> Bool {
        guard !isLoading, !isSaving, proposed.scope == scope else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            let accepted = try await store.save(proposed, expectedRevision: proposed.revision)
            guard accepted.scope == scope, accepted.revision > proposed.revision else {
                throw DomainValidationError.conflict
            }
            value = accepted; failed = false; return true
        } catch { failed = true; return false }
    }
}
