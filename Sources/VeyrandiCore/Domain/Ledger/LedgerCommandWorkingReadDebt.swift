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
            settlements: value.source.settlements + [dated], fees: value.source.fees, policy: value.source.policy,
            repayment: value.source.repayment, payoff: value.source.payoff)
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
            fees: value.fees, policy: value.policy, repayment: value.repayment, payoff: value.payoff)
        debts.upsert(updated, id: \.debt.id)
    }
}

extension LedgerCommandWorkingRead {
    mutating func acceptDebtSettlementChange(
        _ value: ReviewedDebtSettlementChange, command: ScopedReference<CommandResult>, at instant: Date
    ) throws {
        try value.requireCurrentDay(at: instant)
        guard sourceBook.generation == value.basis.storeGeneration, sourceBook.spaceID == value.basis.spaceID else {
            throw DomainValidationError.conflict
        }
        guard sourceBook.capital.debts.contains(value.source), value.source.debt.metadata.state.isActive else {
            throw DomainValidationError.conflict
        }
        let settlements: [DatedDebtSettlement]
        switch value.change {
        case .waiver(let dated):
            if let last = value.source.lastEffectiveSettlementDate, dated.date < last {
                throw DomainValidationError.debtWaiverBeforeSettlement
            }
            try requireWithinOutstanding(dated, source: value.source, basis: value.basis)
            let record = dated.settlement
            let accepted = try DebtSettlement(
                id: record.id, metadata: rebasedMetadata(record.metadata, previous: nil, at: instant),
                debt: record.debt, kind: record.kind, amounts: record.amounts)
            settlements = value.source.settlements + [.init(accepted, date: dated.date, reason: dated.reason)]
        case .reversal(let id):
            settlements = try reversedSettlements(value, id: id, command: command, at: instant)
        }
        let source = value.source
        let debt = try Debt(
            id: source.debt.id,
            metadata: rebasedMetadata(source.debt.metadata, previous: source.debt.metadata, at: instant),
            definition: source.debt.definition)
        debts.upsert(
            try DebtPlan(
                debt: debt, opened: source.opened, terms: source.terms, settlements: settlements, fees: source.fees,
                policy: source.policy, repayment: source.repayment, payoff: source.payoff),
            id: \.debt.id)
    }

    private func requireWithinOutstanding(
        _ dated: DatedDebtSettlement, source: DebtPlan, basis: CalculationReadBasis
    ) throws {
        let context = try FinancialCalculationContext(
            basis: basis, cutoff: dated.date, reportingCurrency: source.debt.definition.principal.currency)
        guard
            let position = try DebtEngine.evaluate(
                source.calculation(events: sourceBook.events), context: context, currentBasis: basis
            ).value
        else { throw DomainValidationError.invalidState("debt waiver calculation unavailable") }
        let amounts = dated.settlement.amounts
        let pairs = [
            (amounts.principal, position.principal), (amounts.interest, position.interest),
            (amounts.fees, position.fees),
        ]
        for (waived, outstanding) in pairs
        where try ExactRational(waived.amount).compared(to: outstanding.value) == .orderedDescending {
            throw DomainValidationError.debtWaiverExceedsOutstanding
        }
    }

    private mutating func reversedSettlements(
        _ value: ReviewedDebtSettlementChange, id: EntityID<DebtSettlement>,
        command: ScopedReference<CommandResult>, at instant: Date
    ) throws -> [DatedDebtSettlement] {
        guard
            let dated = value.source.settlements.first(where: { $0.settlement.id == id }),
            dated.settlement.metadata.state.hasFinancialEffect
        else { throw DomainValidationError.debtSettlementUnavailable }
        let removed = LifecycleState.trashed(removedAt: instant)
        if let event = try value.cashEvent(in: sourceBook) {
            let group = try TrashGroup(
                id: .init(command.id.rawValue), metadata: RecordMetadata(spaceID: spaceID, createdAt: instant),
                members: Set(event.ownedReferences), removedAt: instant, removalCommand: command)
            events.upsert(try rebasedEvent(event, previous: event, at: instant, state: removed), id: \.id)
            trash.append(try LedgerTrashEntry(group: group, priorEvents: [event]))
        }
        let record = dated.settlement
        let reversed = try DebtSettlement(
            id: record.id,
            metadata: rebasedMetadata(record.metadata, previous: record.metadata, at: instant, state: removed),
            debt: record.debt, kind: record.kind, amounts: record.amounts)
        return value.source.settlements.map {
            $0.settlement.id == id
                ? .init(
                    reversed, date: dated.date, actualParts: dated.actualParts, reason: dated.reason,
                    reversalReason: value.reason)
                : $0
        }
    }

    /// The cash of a reversed repayment returns only through a new reviewed repayment.
    func requireRestorableOutsideDebts(_ entry: LedgerTrashEntry) throws {
        let components = Set(entry.priorEvents.flatMap { $0.components.map(\.id) })
        let linked = debts.contains { plan in
            plan.settlements.contains {
                if case .payment(let root) = $0.settlement.kind { components.contains(root.id) } else { false }
            }
        }
        guard !linked else { throw DomainValidationError.invalidState("debt cash requires reviewed command") }
    }
}
