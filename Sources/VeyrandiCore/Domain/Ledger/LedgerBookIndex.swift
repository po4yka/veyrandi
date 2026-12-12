public import Foundation

struct LedgerBookIndex: Hashable, Sendable {
    var receipts: [UUID: Int] = [:]
    var events: [EntityID<LedgerEvent>: Int] = [:]
    var components: Set<EntityID<EventComponent>> = []
    var movements: Set<EntityID<AccountMovement>> = []
    var imported: Set<UUID> = []

    init(events: [LedgerEvent], operations: some Sequence<UUID>, imports: some Sequence<UUID>) {
        for (position, operation) in operations.enumerated() {
            receipts[operation] = position
        }
        for (position, event) in events.enumerated() { index(event, at: position) }
        imported = Set(imports)
    }

    mutating func index(_ event: LedgerEvent, at position: Int) {
        events[event.id] = position
        for component in event.components { components.insert(component.id) }
        for movement in event.movements { movements.insert(movement.id) }
    }

    func canAppend(_ event: LedgerEvent, operationID: UUID) -> Bool {
        events[event.id] == nil && !imported.contains(operationID)
            && event.components.allSatisfy { !components.contains($0.id) }
            && event.movements.allSatisfy { !movements.contains($0.id) }
    }
}

extension LedgerBook {
    static func makeIndex(events: [LedgerEvent], execution: LedgerExecutionState) -> LedgerBookIndex {
        .init(
            events: events, operations: execution.journal.lazy.map(\.command.identity.operationID),
            imports: execution.importedReceipts.lazy.map(\.destinationResult.id.rawValue))
    }

    public func receipt(for operationID: UUID) -> LedgerCommandRecord? {
        index.receipts[operationID].map { journal[$0] }
    }

    public func accepted(_ command: LedgerCommand) -> Bool {
        receipt(for: command.identity.operationID)?.command == command
    }

    public func event(id: EntityID<LedgerEvent>) -> LedgerEvent? {
        index.events[id].map { events[$0] }
    }
}
