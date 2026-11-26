public import VeyrandiCore

struct NativeRelatedLinks {
    private let componentOwners: [EntityID<EventComponent>: EntityID<LedgerEvent>]
    let space: SpaceID
    let bindings: [EntityPointer: EntityPointer]

    init(space: SpaceID, restoration: LedgerRestoredBook) {
        componentOwners = Self.owners(in: restoration.book)
        self.space = space
        bindings = restoration.identityBindings
    }

    init(book: LedgerBook) {
        componentOwners = Self.owners(in: book)
        space = book.spaceID
        var known: [EntityPointer: EntityPointer] = [:]
        func add<T: DomainEntity>(_ values: [EntityID<T>]) {
            for id in values {
                let ref = EntityPointer(ScopedReference<T>(spaceID: book.spaceID, id: id))
                known[ref] = ref
            }
        }
        add(book.events.map(\.id))
        add(Array(componentOwners.keys))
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

    private static func owners(in book: LedgerBook) -> [EntityID<EventComponent>: EntityID<LedgerEvent>] {
        Dictionary(uniqueKeysWithValues: book.events.flatMap { event in event.components.map { ($0.id, event.id) } })
    }

    func link(_ value: NativeLifeRecordLink) -> NativeLifeRecordLink? {
        guard let event = id(value.event), let component = id(value.component), componentOwners[component] == event
        else {
            return nil
        }
        return .init(event: event, component: component)
    }

    func id<T: DomainEntity>(_ id: EntityID<T>) -> EntityID<T>? {
        let source = EntityPointer(ScopedReference<T>(spaceID: space, id: id))
        guard let target = bindings[source], target.isTarget(T.self) else { return nil }
        return .init(target.rawValue)
    }
}
