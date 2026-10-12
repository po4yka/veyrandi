import Foundation

extension CashRetentionState {
    mutating func transfer(_ movements: [AccountMovement], event: LedgerEvent) throws {
        let outgoing = movements.filter { $0.amount.isNegative }
        let incoming = movements.filter { $0.amount.isPositive }
        guard !outgoing.isEmpty, !incoming.isEmpty else {
            try unknownTransfer(movements, event: event)
            return
        }
        if movements.contains(where: { request.transferWeights[$0.id] != nil }) {
            guard movements.allSatisfy({ request.transferWeights[$0.id] != nil }) else {
                throw DomainValidationError.invalidValue("incomplete transfer weights")
            }
            usedWeights.formUnion(movements.map(\.id))
            try bridge(movements, event: event, weights: request.transferWeights)
            return
        }
        let sourceCurrencies = Set(outgoing.map { $0.amount.currency })
        let destinationCurrencies = Set(incoming.map { $0.amount.currency })
        // Without reviewed weights only a one-to-one leg pair has an order-free allocation. Pooling several
        // legs by identifier would give the older lots to an arbitrary leg.
        if sourceCurrencies.count == 1 && destinationCurrencies.count == 1 {
            guard outgoing.count == 1, incoming.count == 1 else {
                try unknownTransfer(movements, event: event)
                return
            }
            let weights = try singleExchangeWeights(outgoing: outgoing, incoming: incoming)
            try bridge(movements, event: event, weights: weights)
            return
        }
        let groups = Dictionary(grouping: movements, by: { $0.amount.currency })
        if try groups.values.allSatisfy({ try $0.count == 2 && net($0).isZero }) {
            for currency in groups.keys.sorted(by: { $0.code < $1.code }) {
                let group = groups[currency] ?? []
                let weights = try Dictionary(
                    uniqueKeysWithValues: group.map {
                        (
                            $0.id,
                            $0.amount.isNegative
                                ? try ExactRational($0.amount.amount).negated() : ExactRational($0.amount.amount)
                        )
                    })
                try bridge(group, event: event, weights: weights)
            }
        } else {
            try unknownTransfer(movements, event: event)
        }
    }

    private func net(_ movements: [AccountMovement]) throws -> ExactRational {
        try movements.reduce(.zero) { try $0.adding(ExactRational($1.amount.amount)) }
    }

    private func singleExchangeWeights(
        outgoing: [AccountMovement], incoming: [AccountMovement]
    ) throws -> [EntityID<AccountMovement>: ExactRational] {
        let source = try net(outgoing).negated()
        let destination = try net(incoming)
        if outgoing.first?.amount.currency == incoming.first?.amount.currency, source != destination {
            throw DomainValidationError.invalidValue("unbalanced cash transfer")
        }
        var weights: [EntityID<AccountMovement>: ExactRational] = [:]
        for movement in outgoing { weights[movement.id] = try ExactRational(movement.amount.amount).negated() }
        for movement in incoming {
            weights[movement.id] = try ExactRational(movement.amount.amount).multiplied(by: source).divided(
                by: destination)
        }
        return weights
    }

    /// Moves lots through a transfer with known leg weights. The lots taken from the source legs are pooled in a
    /// canonical order, and each destination leg receives its share of every pooled lot. Weights fix the
    /// amounts, so no leg identifier decides which lots go to which destination.
    private mutating func bridge(
        _ movements: [AccountMovement], event: LedgerEvent,
        weights: [EntityID<AccountMovement>: ExactRational]
    ) throws {
        let outgoing = movements.filter { $0.amount.isNegative }.sorted(by: CashRetentionStep.precedes)
        let incoming = movements.filter { $0.amount.isPositive }.sorted(by: CashRetentionStep.precedes)
        let sent = try outgoing.reduce(ExactRational.zero) { try $0.adding(weights[$1.id] ?? .zero) }
        let received = try incoming.reduce(ExactRational.zero) { try $0.adding(weights[$1.id] ?? .zero) }
        guard sent == received else { throw DomainValidationError.invalidValue("unbalanced cash transfer weights") }
        var pool: [CashRetentionFragment] = []
        for movement in outgoing {
            let fragments = try takeTransfer(movement, event: event)
            let amount = try ExactRational(movement.amount.amount).negated()
            let factor = try (weights[movement.id] ?? .zero).divided(by: amount)
            for fragment in fragments {
                try pool.append(
                    CashRetentionFragment(origin: fragment.origin, amount: fragment.amount.multiplied(by: factor)))
            }
        }
        pool.sort { $0.origin.precedes($1.origin) }
        for movement in incoming where tracked(movement, date: event.dates.financialDate) {
            let share = try ExactRational(movement.amount.amount).divided(by: sent)
            for fragment in pool {
                try queues[movement.accountUnit, default: .init()].receive(
                    CashRetentionFragment(origin: fragment.origin, amount: fragment.amount.multiplied(by: share)))
            }
        }
    }

    private mutating func takeTransfer(
        _ movement: AccountMovement, event: LedgerEvent
    ) throws -> [CashRetentionFragment] {
        let origin = CashReceiptOrigin.unknownMovement(.init(spaceID: read.ledger.spaceID, id: movement.id))
        let amount = try ExactRational(movement.amount.amount).negated()
        guard tracked(movement, date: event.dates.financialDate) else {
            return [CashRetentionFragment(origin: origin, amount: amount)]
        }
        return try queues[movement.accountUnit, default: .init()].take(amount, fallback: origin)
    }

    func tracked(_ movement: AccountMovement, date: FinancialDate) -> Bool {
        isParticipating(movement.accountUnit) && (anchors[movement.accountUnit].map { date >= $0 } ?? true)
    }

    private mutating func unknownTransfer(_ movements: [AccountMovement], event: LedgerEvent) throws {
        gaps.insert("unavailable transfer origin allocation: " + event.id.rawValue.uuidString)
        for movement in movements where tracked(movement, date: event.dates.financialDate) {
            if movement.amount.isNegative {
                _ = try takeTransfer(movement, event: event)
            } else {
                try queues[movement.accountUnit, default: .init()].receive(
                    CashRetentionFragment(
                        origin: .unknownMovement(.init(spaceID: read.ledger.spaceID, id: movement.id)),
                        amount: ExactRational(movement.amount.amount)))
            }
        }
    }
}
