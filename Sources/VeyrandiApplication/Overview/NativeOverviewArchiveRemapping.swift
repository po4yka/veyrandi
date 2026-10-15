import Foundation
public import VeyrandiCore

public extension NativeOverviewState {
    /// Rebind personal inputs to a distinct restored book without granting financial write authority.
    func restoring(using restored: LedgerRestoredBook, ownerID: EntityID<LocalIdentity>) throws -> Self {
        guard restored.book.spaceID != scope.spaceID else { throw DomainValidationError.scopeMismatch }
        let destinationIDs = Set(restored.book.events.map { $0.id.rawValue })
        let contexts = try trips.map { trip in
            let links = try Set(
                trip.linkedEventIDs.map { id in
                    let source = ScopedReference<LedgerEvent>(spaceID: scope.spaceID, id: .init(id))
                    if restored.identityBindings[EntityPointer(source)] != nil {
                        return try restored.reference(for: source).id.rawValue
                    }
                    // An expired source stays unavailable; it must never attach to an unrelated destination event.
                    guard !destinationIDs.contains(id) else { throw DomainValidationError.conflict }
                    return id
                })
            return try NativeOverviewTrip(
                id: trip.id, definition: trip.definition, linkedEventIDs: links, isClosed: trip.isClosed)
        }
        return try .init(
            scope: .init(ownerID: ownerID, spaceID: restored.book.spaceID), revision: revision,
            blocks: blocks, cashFlowMode: cashFlowMode, trips: contexts, workInsight: workInsight)
    }
}
