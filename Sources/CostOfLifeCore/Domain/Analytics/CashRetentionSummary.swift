extension CashRetentionState {
    mutating func result() throws -> FinancialCalculationResult<CashRetentionResult> {
        var remaining: [CashRetentionLot] = []
        var deficits: [CashRetentionDeficit] = []
        for unit in read.ledger.units {
            let reference = ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: unit.id)
            let queue = queues[reference] ?? .init()
            remaining += queue.remaining.map {
                CashRetentionLot(
                    origin: $0.origin, unit: reference,
                    amount: ExactQuantity(value: $0.amount, unit: .money(unit.currency)))
            }
            if queue.deficit.isPositive {
                deficits.append(
                    CashRetentionDeficit(
                        unit: reference, amount: ExactQuantity(value: queue.deficit, unit: .money(unit.currency))))
                gaps.insert("unmatched spending: " + unit.id.rawValue.uuidString)
            }
        }
        let summaries = try Set(read.ledger.units.map(\.currency)).sorted { $0.code < $1.code }.map { currency in
            try summary(currency, remaining: remaining)
        }
        return try .init(
            context: read.context, formula: "cash.retention",
            value: CashRetentionResult(
                read: read,
                request: request, remaining: remaining, consumed: consumed, summaries: summaries, deficits: deficits),
            gaps: Array(gaps))
    }

    private func summary(_ currency: Currency, remaining: [CashRetentionLot]) throws -> CashRetentionCurrencySummary {
        var known = ExactRational.zero
        var unknown = ExactRational.zero
        var moneyDays = ExactRational.zero
        var retained = ExactRational.zero
        for item in consumed {
            guard eligible(item, currency: currency) else { continue }
            if let days = item.ageDays {
                known = try known.adding(item.lot.amount.value)
                moneyDays = try moneyDays.adding(
                    item.lot.amount.value.multiplied(by: ExactRational(ExactDecimal(integer: Int64(days)))))
            } else {
                unknown = try unknown.adding(item.lot.amount.value)
            }
        }
        for lot in remaining where lot.amount.unit == .money(currency) {
            retained = try retained.adding(lot.amount.value)
        }
        let unit = NumericUnit.money(currency)
        return try CashRetentionCurrencySummary(
            currency: currency, knownConsumed: ExactQuantity(value: known, unit: unit),
            unknownConsumed: ExactQuantity(value: unknown, unit: unit),
            weightedAgeDays: known.isPositive ? moneyDays.divided(by: known) : nil,
            retained: ExactQuantity(value: retained, unit: unit))
    }
    private func eligible(_ item: CashRetentionConsumption, currency: Currency) -> Bool {
        item.lot.amount.unit == .money(currency) && request.window.contains(item.date)
            && request.spendingPurposes.contains(item.purpose)
    }

}
