public enum CashRetentionEngine {
    public static func evaluate(
        read: CashRetentionRead, current: CalculationReadBasis,
        request: CashRetentionRequest
    ) throws -> FinancialCalculationResult<CashRetentionResult> {
        try read.context.requireCurrent(current)
        guard request.window.end <= read.context.cutoff, read.ledger.events.count <= request.maximumEvents else {
            throw DomainValidationError.outOfRange("cash retention read")
        }
        let principalIDs = Set(
            read.ledger.events.flatMap { event in
                let components = Set(event.components.filter { $0.purpose == .transferPrincipal }.map(\.id))
                return event.movements.filter { components.contains($0.component.id) }.map(\.id)
            })
        guard Set(request.transferWeights.keys).isSubset(of: principalIDs),
            read.ledger.events.reduce(0, { $0 + $1.movements.count }) <= 100000
        else {
            throw DomainValidationError.outOfRange("cash retention movements")
        }
        var state = try CashRetentionState(read: read, request: request)
        for step in try CashRetentionStep.ordered(read.ledger.events, through: request.window.end) {
            try state.apply(step)
        }
        return try state.result()
    }
}

struct CashRetentionState {
    let read: CashRetentionRead
    let request: CashRetentionRequest
    var queues: [ScopedReference<AccountUnit>: CashRetentionQueue] = [:]
    var anchors: [ScopedReference<AccountUnit>: FinancialDate] = [:]
    var consumed: [CashRetentionConsumption] = []
    var gaps: Set<String> = []
    /// Units of liquid-funding accounts with financial effect. Other units are outside the cash system.
    let participating: [AccountUnit]
    private let participatingReferences: Set<ScopedReference<AccountUnit>>

    init(read: CashRetentionRead, request: CashRetentionRequest) throws {
        self.read = read
        self.request = request
        let accounts = Dictionary(read.ledger.accounts.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        participating = read.ledger.units.filter { unit in
            unit.metadata.state.hasFinancialEffect
                && accounts[unit.account.id].map { $0.metadata.state.hasFinancialEffect && $0.inclusion.liquidFunding }
                    ?? false
        }
        participatingReferences = Set(
            participating.map { ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: $0.id) })
        var openings: [ScopedReference<AccountUnit>: AccountOpening] = [:]
        for opening in read.ledger.openings where opening.metadata.state.hasFinancialEffect {
            openings[opening.accountUnit] = openings[opening.accountUnit] ?? opening
        }
        for unit in participating {
            let reference = ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: unit.id)
            var queue = CashRetentionQueue()
            if let opening = openings[reference] {
                anchors[reference] = opening.date
                if opening.date <= request.window.end {
                    if opening.amount.isPositive {
                        queue.fragments.append(
                            CashRetentionFragment(
                                origin: .unknownOpening(
                                    .init(
                                        spaceID: read.ledger.spaceID,
                                        id: opening.id)), amount: ExactRational(opening.amount.amount)))
                        gaps.insert("unknown opening origin: " + opening.id.rawValue.uuidString)
                    } else if opening.amount.isNegative {
                        queue.deficit = try ExactRational(opening.amount.amount).negated()
                        gaps.insert("opening deficit: " + opening.id.rawValue.uuidString)
                    }
                } else {
                    gaps.insert("opening after window end: " + opening.id.rawValue.uuidString)
                }
            } else {
                gaps.insert("missing opening: " + unit.id.rawValue.uuidString)
            }
            queues[reference] = queue
        }
    }

    func isParticipating(_ unit: ScopedReference<AccountUnit>) -> Bool { participatingReferences.contains(unit) }

    mutating func apply(_ step: CashRetentionStep) throws {
        switch step.kind {
        case .transfer(let principal):
            try transfer(principal, event: step.event)
        case .receipt(let movement, let component), .spend(let movement, let component):
            guard tracked(movement, date: step.event.dates.financialDate) else { return }
            try apply(movement, component: component, event: step.event)
        }
    }

    mutating func apply(_ movement: AccountMovement, component: EventComponent, event: LedgerEvent) throws {
        let reference = ScopedReference<AccountMovement>(spaceID: read.ledger.spaceID, id: movement.id)
        if movement.amount.isPositive {
            let origin: CashReceiptOrigin =
                request.receiptPurposes.contains(component.purpose)
                ? .received(movement: reference, date: event.dates.financialDate) : .unknownMovement(reference)
            try queues[movement.accountUnit, default: .init()].receive(
                CashRetentionFragment(origin: origin, amount: ExactRational(movement.amount.amount)))
            if origin.date == nil { gaps.insert("unknown receipt origin: " + movement.id.rawValue.uuidString) }
        } else {
            let taken = try queues[movement.accountUnit, default: .init()].take(
                ExactRational(movement.amount.amount).negated(), fallback: .unknownMovement(reference))
            for fragment in taken {
                let lot = CashRetentionLot(
                    origin: fragment.origin, unit: movement.accountUnit,
                    amount: ExactQuantity(value: fragment.amount, unit: .money(movement.amount.currency)))
                consumed.append(
                    CashRetentionConsumption(
                        lot: lot, movement: reference,
                        event: .init(spaceID: read.ledger.spaceID, id: event.id), date: event.dates.financialDate,
                        purpose: component.purpose,
                        ageDays: fragment.origin.date.map { $0.days(to: event.dates.financialDate) }))
                if fragment.origin.date == nil {
                    gaps.insert("unknown consumption origin: " + movement.id.rawValue.uuidString)
                }
            }
        }
    }
}
