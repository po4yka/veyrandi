/// Event components of one debt input found by identity, built once so a settlement part costs a lookup instead of a
/// scan of every event. When an identity repeats, the first event wins, as a linear search would.
struct DebtEventIndex {
    struct Entry {
        let event: LedgerEvent
        let component: EventComponent
        let movements: [AccountMovement]
    }

    private let entries: [EntityID<EventComponent>: Entry]

    init(_ events: [LedgerEvent]) {
        var entries: [EntityID<EventComponent>: Entry] = [:]
        for event in events {
            let movements = Dictionary(grouping: event.movements, by: \.component.id)
            for component in event.components where entries[component.id] == nil {
                entries[component.id] = Entry(
                    event: event, component: component, movements: movements[component.id] ?? [])
            }
        }
        self.entries = entries
    }

    subscript(component: ScopedReference<EventComponent>) -> Entry? { entries[component.id] }
}
