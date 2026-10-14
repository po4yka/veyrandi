import Foundation

extension LedgerCommandWorkingRead {
    mutating func updateCapitalOwner(_ operation: LedgerCommandOperation, at instant: Date) throws {
        switch operation {
        case .debt(let value): try updateDebt(value, at: instant)
        case .reviewedDebtSettlement(let value): try acceptDebtRepayment(value, at: instant)
        default: throw DomainValidationError.invalidValue("capital command")
        }
    }

    private mutating func acceptDebtRepayment(_ value: ReviewedDebtSettlement, at instant: Date) throws {
        try value.requireCurrentDay(at: instant)
        let projection = try DebtRepaymentProjection.evaluate(value, in: sourceBook)
        guard !projection.requiresOverpaymentConfirmation || value.confirmedOverpayment else {
            throw DomainValidationError.invalidState("debt overpayment confirmation required")
        }
        let event = try rebasedEvent(value.event, previous: nil, at: instant)
        let original = value.settlement.settlement
        let settlement = try DebtSettlement(
            id: original.id, metadata: rebasedMetadata(original.metadata, previous: nil, at: instant),
            debt: original.debt, kind: original.kind, amounts: original.amounts)
        let dated = DatedDebtSettlement(
            settlement, date: value.settlement.date, actualParts: value.settlement.actualParts)
        let debt = try Debt(
            id: value.source.debt.id,
            metadata: rebasedMetadata(value.source.debt.metadata, previous: value.source.debt.metadata, at: instant),
            definition: value.source.debt.definition)
        let plan = try DebtPlan(
            debt: debt, opened: value.source.opened, terms: value.source.terms,
            settlements: value.source.settlements + [dated], fees: value.source.fees, policy: value.source.policy)
        events.append(event); debts.upsert(plan, id: \.debt.id)
    }

    mutating func updateDebt(_ value: DebtPlan, at instant: Date) throws {
        let old = debts.first { $0.debt.id == value.debt.id }
        // Financial settlement links are accepted only through their separate reviewed command.
        guard value.settlements == (old?.settlements ?? []) else {
            throw DomainValidationError.invalidState("debt settlements require reviewed acceptance")
        }
        if let old, !old.settlements.isEmpty {
            guard old.debt.definition.principal.currency == value.debt.definition.principal.currency else {
                throw DomainValidationError.invalidState("historical debt currency")
            }
        }
        let debt = try Debt(
            id: value.debt.id,
            metadata: rebasedMetadata(value.debt.metadata, previous: old?.debt.metadata, at: instant),
            definition: value.debt.definition)
        let updated = try DebtPlan(
            debt: debt, opened: value.opened, terms: value.terms, settlements: value.settlements,
            fees: value.fees, policy: value.policy)
        debts.upsert(updated, id: \.debt.id)
    }
}
