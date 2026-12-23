import Foundation
public import VeyrandiCore

public extension NativeOverviewState {
    func restoring(using restored: LedgerRestoredBook, ownerID: EntityID<LocalIdentity>) throws -> Self {
        guard restored.book.spaceID != scope.spaceID else { throw DomainValidationError.scopeMismatch }
        let destinationIDs = Set(restored.book.events.map { $0.id.rawValue })
        let contexts = try trips.map { trip in
            var mapped: [UUID: UUID] = [:]
            for id in trip.linkedEventIDs {
                let source = ScopedReference<LedgerEvent>(spaceID: scope.spaceID, id: .init(id))
                if restored.identityBindings[EntityPointer(source)] != nil {
                    mapped[id] = try restored.reference(for: source).id.rawValue
                } else {
                    guard !destinationIDs.contains(id) else { throw DomainValidationError.conflict }
                    mapped[id] = id
                }
            }
            let sharing = trip.extras.sharing
            let payers = Dictionary(
                sharing.payers.compactMap { key, member in mapped[key].map { ($0, member) } },
                uniquingKeysWith: { first, _ in first })
            let plan = try trip.extras.categoryPlan.compactMap { row -> NativeTripCategoryBudget? in
                let source = ScopedReference<VeyrandiCore.Category>(spaceID: scope.spaceID, id: row.category)
                guard restored.identityBindings[EntityPointer(source)] != nil else { return nil }
                return try .init(category: restored.reference(for: source).id, planned: row.planned)
            }
            let extras = NativeTripExtras(
                travelCurrency: trip.extras.travelCurrency,
                sharing: try .init(members: sharing.members, payers: payers, settlements: sharing.settlements),
                categoryPlan: plan)
            return try NativeOverviewTrip(
                id: trip.id, definition: trip.definition, linkedEventIDs: Set(mapped.values), isClosed: trip.isClosed,
                extras: extras, evenExpenseIDs: Set(trip.evenExpenseIDs.compactMap { mapped[$0] }))
        }
        var work = workInsight
        if let current = workInsight, case .record(let id) = current.cost {
            let source = ScopedReference<LedgerEvent>(spaceID: scope.spaceID, id: id)
            if restored.identityBindings[EntityPointer(source)] != nil {
                work = try .init(
                    cost: .record(try restored.reference(for: source).id), earnings: current.earnings,
                    period: current.period)
            }
        }
        return try .init(
            scope: .init(ownerID: ownerID, spaceID: restored.book.spaceID), revision: revision,
            blocks: blocks, cashFlowMode: cashFlowMode, trips: contexts, workInsight: work)
    }
}

extension NativeOverviewState {
    public func resolvingLinks(in book: LedgerBook, owner: EntityID<LocalIdentity>) throws -> Self {
        guard scope.spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        let events = Set(book.events.map(\.id.rawValue))
        let categories = Set(book.catalog.categories.map(\.id))
        let kept = try trips.map { trip in
            let links = trip.linkedEventIDs.intersection(events)
            let extras = trip.extras
            let sharing = try NativeTripSharing(
                members: extras.sharing.members, payers: extras.sharing.payers.filter { links.contains($0.key) },
                settlements: extras.sharing.settlements)
            return try NativeOverviewTrip(
                id: trip.id, definition: trip.definition, linkedEventIDs: links, isClosed: trip.isClosed,
                extras: .init(
                    travelCurrency: extras.travelCurrency, sharing: sharing,
                    categoryPlan: extras.categoryPlan.filter { categories.contains($0.category) }),
                evenExpenseIDs: trip.evenExpenseIDs.intersection(links))
        }
        return try .init(
            scope: .init(ownerID: owner, spaceID: book.spaceID), blocks: blocks,
            cashFlowMode: cashFlowMode, trips: kept, workInsight: workInsight)
    }
}
