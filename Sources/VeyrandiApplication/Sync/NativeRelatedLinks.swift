public import VeyrandiCore

struct NativeRelatedLinks {
    let space: SpaceID
    let bindings: [EntityPointer: EntityPointer]

    init(space: SpaceID, restoration: LedgerRestoredBook) {
        self.space = space
        bindings = restoration.identityBindings
    }

    init(book: LedgerBook) {
        space = book.spaceID
        var known: [EntityPointer: EntityPointer] = [:]
        func add<T: DomainEntity>(_ values: [EntityID<T>]) {
            for id in values {
                let ref = EntityPointer(ScopedReference<T>(spaceID: book.spaceID, id: id))
                known[ref] = ref
            }
        }
        add(book.events.map(\.id))
        add(book.events.flatMap { $0.components.map(\.id) })
        add(book.accounts.map(\.id))
        add(book.units.map(\.id))
        add(book.catalog.categories.map(\.id))
        add(book.catalog.counterparties.map(\.id))
        add(book.catalog.tags.map(\.id))
        add(book.planning.targets.map(\.id))
        add(book.planning.goals.map(\.id))
        add(book.planning.allocations.map(\.id))
        bindings = known
    }

    func id<T: DomainEntity>(_ id: EntityID<T>) -> EntityID<T>? {
        let source = EntityPointer(ScopedReference<T>(spaceID: space, id: id))
        guard let target = bindings[source], target.isTarget(T.self) else { return nil }
        return .init(target.rawValue)
    }
}
