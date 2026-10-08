import Foundation

/// One replay step. Within a financial day, receipts come first, then principal transfers, then
/// spending, so an entry order of the same facts never changes the result. Each class is ordered
/// by the event recorded time, then event ID bytes, then movement ID bytes.
struct CashRetentionStep {
    enum Kind {
        case receipt(AccountMovement, EventComponent)
        case transfer([AccountMovement])
        case spend(AccountMovement, EventComponent)

        var rank: Int {
            switch self {
            case .receipt: 0
            case .transfer: 1
            case .spend: 2
            }
        }
    }

    let event: LedgerEvent
    let kind: Kind
    private let eventKey: [UInt8]
    private let movementKey: [UInt8]

    private init(event: LedgerEvent, kind: Kind, movementID: UUID?) {
        self.event = event
        self.kind = kind
        eventKey = Self.bytes(event.id.rawValue)
        movementKey = movementID.map(Self.bytes) ?? []
    }

    static func ordered(_ events: [LedgerEvent], through end: FinancialDate) throws -> [CashRetentionStep] {
        var steps: [CashRetentionStep] = []
        for event in events where event.metadata.state.hasFinancialEffect && event.dates.financialDate <= end {
            let principalIDs = Set(event.components.filter { $0.purpose == .transferPrincipal }.map(\.id))
            let principal = event.movements.filter { principalIDs.contains($0.component.id) }
            if !principal.isEmpty { steps.append(.init(event: event, kind: .transfer(principal), movementID: nil)) }
            // A zero movement, such as the neutral movement of a retained deposit, moves no cash.
            for movement in event.movements
            where !principalIDs.contains(movement.component.id) && !movement.amount.isZero {
                guard let component = event.components.first(where: { $0.id == movement.component.id }) else {
                    throw DomainValidationError.missingReference("cash movement component")
                }
                let kind: Kind =
                    movement.amount.isPositive ? .receipt(movement, component) : .spend(movement, component)
                steps.append(.init(event: event, kind: kind, movementID: movement.id.rawValue))
            }
        }
        return steps.sorted { $0.precedes($1) }
    }

    private func precedes(_ other: CashRetentionStep) -> Bool {
        let (left, right) = (event.dates, other.event.dates)
        if left.financialDate != right.financialDate { return left.financialDate < right.financialDate }
        if kind.rank != other.kind.rank { return kind.rank < other.kind.rank }
        if left.recordedAt != right.recordedAt { return left.recordedAt < right.recordedAt }
        if eventKey != other.eventKey { return eventKey.lexicographicallyPrecedes(other.eventKey) }
        return movementKey.lexicographicallyPrecedes(other.movementKey)
    }

    static func bytes(_ uuid: UUID) -> [UInt8] { withUnsafeBytes(of: uuid.uuid) { Array($0) } }

    /// Orders movements by their identifier bytes, the same key as the replay steps.
    static func precedes(_ left: AccountMovement, _ right: AccountMovement) -> Bool {
        bytes(left.id.rawValue).lexicographicallyPrecedes(bytes(right.id.rawValue))
    }
}
