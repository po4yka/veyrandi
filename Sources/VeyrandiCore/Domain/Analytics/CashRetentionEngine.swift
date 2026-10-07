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
        let events = read.ledger.events.filter {
            $0.metadata.state.hasFinancialEffect && $0.dates.financialDate <= request.window.end
        }.sorted {
            if $0.dates.financialDate != $1.dates.financialDate {
                return $0.dates.financialDate < $1.dates.financialDate
            }
            if $0.dates.recordedAt != $1.dates.recordedAt { return $0.dates.recordedAt < $1.dates.recordedAt }
            return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        for event in events { try state.apply(event) }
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

    init(read: CashRetentionRead, request: CashRetentionRequest) throws {
        self.read = read
        self.request = request
        for unit in read.ledger.units {
            let reference = ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: unit.id)
            var queue = CashRetentionQueue()
            if let opening = read.ledger.openings.first(where: {
                $0.accountUnit == reference && $0.metadata.state.hasFinancialEffect
            }) {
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

    mutating func apply(_ event: LedgerEvent) throws {
        let principalIDs = Set(event.components.filter { $0.purpose == .transferPrincipal }.map(\.id))
        let principal = event.movements.filter { principalIDs.contains($0.component.id) }
        if !principal.isEmpty { try transfer(principal, event: event) }
        let movements = event.movements.filter { !principalIDs.contains($0.component.id) }.sorted {
            if $0.amount.isPositive != $1.amount.isPositive { return $0.amount.isPositive }
            return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        for movement in movements {
            guard anchors[movement.accountUnit].map({ event.dates.financialDate >= $0 }) ?? true else { continue }
            guard let component = event.components.first(where: { $0.id == movement.component.id }) else {
                throw DomainValidationError.missingReference("cash movement component")
            }
            try apply(movement, component: component, event: event)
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
