import Foundation

extension CashRetentionState {
    mutating func result() throws -> FinancialCalculationResult<CashRetentionResult> {
        var remaining: [CashRetentionLot] = []
        var deficits: [CashRetentionDeficit] = []
        for unit in participating {
            let reference = ScopedReference<AccountUnit>(spaceID: read.ledger.spaceID, id: unit.id)
            let queue = queues[reference] ?? .init()
            // A balance without an opening anchor lacks the unknown opening balance, used or not.
            if anchors[reference] == nil && (!queue.remaining.isEmpty || queue.deficit.isPositive) {
                gaps.insert("missing opening: " + unit.id.rawValue.uuidString)
            }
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
        addConsumptionGaps()
        for id in request.transferWeights.keys where !usedWeights.contains(id) {
            gaps.insert("unused transfer weight: " + id.rawValue.uuidString)
        }
        let summaries = try Set(participating.map(\.currency)).sorted { $0.code < $1.code }.map { currency in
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
        var unmatched = ExactRational.zero
        var moneyDays = ExactRational.zero
        var retained = ExactRational.zero
        for item in consumed {
            guard eligible(item, currency: currency) else { continue }
            if let days = item.ageDays {
                known = try known.adding(item.lot.amount.value)
                moneyDays = try moneyDays.adding(
                    item.lot.amount.value.multiplied(by: ExactRational(ExactDecimal(integer: Int64(days)))))
            } else if case .unmatchedSpending = item.lot.origin {
                unmatched = try unmatched.adding(item.lot.amount.value)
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
            unmatchedConsumed: ExactQuantity(value: unmatched, unit: unit),
            weightedAgeDays: known.isPositive ? moneyDays.divided(by: known) : nil,
            retained: ExactQuantity(value: retained, unit: unit))
    }
    /// Consumption gaps use the predicate of the summaries, so a gap never describes an item they leave out.
    private mutating func addConsumptionGaps() {
        for item in consumed where eligible(item) {
            if anchors[item.lot.unit] == nil { gaps.insert("missing opening: " + item.lot.unit.id.rawValue.uuidString) }
            guard item.ageDays == nil else { continue }
            let kind: String
            if case .unmatchedSpending = item.lot.origin {
                kind = "unmatched consumption"
            } else {
                kind = "unknown consumption origin"
            }
            gaps.insert(kind + ": " + item.movement.id.rawValue.uuidString)
        }
    }

    private func eligible(_ item: CashRetentionConsumption) -> Bool {
        request.window.contains(item.date) && request.spendingPurposes.contains(item.purpose)
    }

    private func eligible(_ item: CashRetentionConsumption, currency: Currency) -> Bool {
        item.lot.amount.unit == .money(currency) && eligible(item)
    }

}
