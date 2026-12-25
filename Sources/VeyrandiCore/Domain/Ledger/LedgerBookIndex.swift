public import Foundation

struct LedgerPositions<ID: Hashable & Sendable>: Hashable, Sendable {
    private var buckets = Array(repeating: [ID: Int](), count: 64)

    subscript(id: ID) -> Int? {
        get { buckets[id.hashValue & (buckets.count - 1)][id] }
        set { buckets[id.hashValue & (buckets.count - 1)][id] = newValue }
    }
}

struct LedgerBookIndex: Hashable, Sendable {
    var receipts = LedgerPositions<UUID>()
    var events = LedgerPositions<EntityID<LedgerEvent>>()
    var components = LedgerPositions<EntityID<EventComponent>>()
    var splits = LedgerPositions<EntityID<ClassificationSplit>>()
    var refunds: [EntityID<EventComponent>: Set<Int>] = [:]
    var settlements: [EntityID<LedgerEvent>: Set<Int>] = [:]
    var linkedRefunds: [Int] = []
    var byDate: [Int] = []
    var movements = LedgerPositions<EntityID<AccountMovement>>()
    var imported: Set<UUID> = []

    init(events: [LedgerEvent], operations: some Sequence<UUID>, imports: some Sequence<UUID>) {
        for (position, operation) in operations.enumerated() {
            receipts[operation] = position
        }
        for (position, event) in events.enumerated() { index(event, at: position) }
        byDate = events.indices.sorted { Self.newer(events[$0], events[$1]) }
        imported = Set(imports)
    }

    mutating func index(_ event: LedgerEvent, at position: Int) {
        events[event.id] = position
        for component in event.components { components[component.id] = position }
        for split in event.content.classifications { splits[split.id] = position }
        if let settled = event.content.annotations.settles { settlements[settled.id, default: []].insert(position) }
        if !event.content.annotations.refundLinks.isEmpty { linkedRefunds.append(position) }
        for link in event.content.annotations.refundLinks {
            if let purchase = link.purchase { refunds[purchase.id, default: []].insert(position) }
        }
        for movement in event.movements { movements[movement.id] = position }
    }

    static func newer(_ lhs: LedgerEvent, _ rhs: LedgerEvent) -> Bool {
        if lhs.dates.financialDate != rhs.dates.financialDate {
            return lhs.dates.financialDate > rhs.dates.financialDate
        }
        if lhs.dates.recordedAt != rhs.dates.recordedAt { return lhs.dates.recordedAt > rhs.dates.recordedAt }
        return lhs.id.rawValue < rhs.id.rawValue
    }

    func firstPosition(where matches: (Int) -> Bool) -> Int {
        var low = 0
        var high = byDate.count
        while low < high {
            let mid = low + (high - low) / 2
            if matches(byDate[mid]) { high = mid } else { low = mid + 1 }
        }
        return low
    }

    mutating func record(_ event: LedgerEvent, prior: LedgerPages<LedgerEvent>, position: Int) {
        if position < prior.count {
            let old = prior[position]
            for split in old.content.classifications { splits[split.id] = nil }
            for split in event.content.classifications { splits[split.id] = position }
            guard old.dates != event.dates else { return }
            let offset = firstPosition { !Self.newer(prior[$0], old) }
            byDate.remove(at: offset)
        } else {
            index(event, at: position)
        }
        let offset = firstPosition { Self.newer(event, prior[$0]) }
        byDate.insert(position, at: offset)
    }
}

extension LedgerBook {
    static func makeIndex(events: [LedgerEvent], execution: LedgerExecutionState) -> LedgerBookIndex {
        .init(
            events: events, operations: execution.journal.lazy.map(\.command.identity.operationID),
            imports: execution.importedReceipts.lazy.map(\.destinationResult.id.rawValue))
    }

    public func refunds(
        of purchase: EntityID<LedgerEvent>, component: EntityID<EventComponent>, earlier: [EntityID<LedgerEvent>]
    ) -> [LedgerEvent] {
        var positions = index.refunds[component] ?? []
        positions.formUnion(index.settlements[purchase] ?? [])
        positions.formUnion(earlier.compactMap { index.events[$0] })
        return positions.sorted().map { eventRows[$0] }
    }

    public var linkedRefunds: some Sequence<LedgerEvent> {
        index.linkedRefunds.lazy.map { eventRows[$0] }
    }

    public func expenseDate(of component: EntityID<EventComponent>) -> FinancialDate? {
        guard let position = index.components[component] else { return nil }
        let event = eventRows[position]
        guard event.components.contains(where: { $0.id == component && $0.purpose == .expense }) else { return nil }
        return event.dates.financialDate
    }

    public var eventDates: ClosedRange<FinancialDate>? {
        guard let newest = index.byDate.first, let oldest = index.byDate.last else { return nil }
        return eventRows[oldest].dates.financialDate...eventRows[newest].dates.financialDate
    }

    public func recentEvents(asOf date: FinancialDate) -> some Sequence<LedgerEvent> {
        let start = index.firstPosition { eventRows[$0].dates.financialDate <= date }
        return index.byDate[start...].lazy.map { eventRows[$0] }.filter { $0.metadata.state.isActive }
    }

    public func firstEvent(on date: FinancialDate, matching matches: (LedgerEvent) -> Bool) -> LedgerEvent? {
        let start = index.firstPosition { eventRows[$0].dates.financialDate <= date }
        let end = index.firstPosition { eventRows[$0].dates.financialDate < date }
        var found: Int?
        for offset in index.byDate[start..<end] where offset < (found ?? eventRows.count) {
            if matches(eventRows[offset]) { found = offset }
        }
        return found.map { eventRows[$0] }
    }

    func events(in period: FinancialDateRange) -> [LedgerEvent] {
        let start = index.firstPosition { eventRows[$0].dates.financialDate <= period.end }
        let end = index.firstPosition { eventRows[$0].dates.financialDate < period.start }
        return index.byDate[start..<end].map { eventRows[$0] }
    }

    public func receipt(for operationID: UUID) -> LedgerCommandRecord? {
        index.receipts[operationID].map { execution.journalRows[$0] }
    }

    public func accepted(_ command: LedgerCommand) -> Bool {
        receipt(for: command.identity.operationID)?.command == command
    }

    public func position(of id: EntityID<LedgerEvent>) -> Int? { index.events[id] }

    public func event(containing component: EntityID<EventComponent>) -> LedgerEvent? {
        index.components[component].map { eventRows[$0] }
    }

    public func event(id: EntityID<LedgerEvent>) -> LedgerEvent? {
        index.events[id].map { eventRows[$0] }
    }
}
