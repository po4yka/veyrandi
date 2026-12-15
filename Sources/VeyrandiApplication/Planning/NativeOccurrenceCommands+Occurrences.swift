public import VeyrandiCore

extension NativeOccurrenceCommands {
    public static func change(
        _ occurrence: NativeOccurrence, amount: Money, dueDate: FinancialDate, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.payments.isEmpty, occurrence.isOpen, dueDate >= occurrence.slot else {
            throw DomainValidationError.invalidValue("changed payment")
        }
        try amount.require(currency: occurrence.amount.currency)
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        return try changeOverride(
            CalendarOverride(
                key: occurrence.key, dueDate: dueDate == occurrence.slot ? nil : dueDate, amount: amount),
            of: occurrence, plan: plan, action: "change", read: read, stamp: stamp)
    }

    public static func approve(
        _ occurrence: NativeOccurrence, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.isOpen, occurrence.payments.isEmpty, occurrence.isDue, !occurrence.isEstimate else {
            throw DomainValidationError.invalidState("approved payment")
        }
        let event = try record(
            occurrence, plan: plan, amount: occurrence.amount, on: occurrence.dueDate, read: read, stamp: stamp)
        let reference = ScopedReference<LedgerEvent>(spaceID: read.ledger.spaceID, id: event.id)
        let existing = plan.occurrences.first { $0.key.slot == occurrence.slot }
        let accepted = try Occurrence(
            id: existing?.id ?? EntityID(),
            metadata: existing?.metadata ?? RecordMetadata(spaceID: read.ledger.spaceID, createdAt: stamp.instant),
            key: existing?.key ?? occurrence.key, outcome: .actual(reference))
        let next = try replacing(plan, occurrences: upserting(accepted, in: plan.occurrences))
        return try command(next, original: plan, event: event, action: "approve", read: read, stamp: stamp)
    }

    public static func record(
        _ occurrence: NativeOccurrence, amount: Money, on day: FinancialDate, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.isOpen, amount.amount <= occurrence.unlinked.amount else {
            throw DomainValidationError.outOfRange("recorded payment")
        }
        let event = try record(occurrence, plan: plan, amount: amount, on: day, read: read, stamp: stamp)
        let component = try require(event.components.first)
        let next = try covering(occurrence, with: component, amount: amount, plan: plan, stamp: stamp, read: read)
        return try command(next.plan, original: plan, event: event, action: "record", read: read, stamp: stamp)
    }

    public static func link(
        _ occurrence: NativeOccurrence, record: EntityID<LedgerEvent>, amount: Money, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.isOpen, amount.amount <= occurrence.unlinked.amount,
            let candidate = try NativeOccurrenceAgenda.linkCandidates(for: occurrence, in: read.ledger)
                .first(where: { $0.event.id == record }),
            amount.amount <= candidate.free.amount
        else { throw DomainValidationError.outOfRange("linked payment") }
        let next = try covering(
            occurrence, with: candidate.component, amount: amount, plan: plan, stamp: stamp, read: read)
        var prepared = try command(next.plan, original: plan, action: "link", read: read, stamp: stamp)
        prepared = .init(
            command: prepared.command, expectedBasis: prepared.expectedBasis,
            undo: .unlink(plan: plan.payment.id, coverage: next.coverage))
        return prepared
    }

    public static func unlink(
        _ payment: NativeOccurrencePayment, of occurrence: NativeOccurrence, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        guard let coverage = payment.coverage else { throw DomainValidationError.invalidState("approved record") }
        return try retire(coverage, plan: occurrence.plan, read: read, stamp: stamp)
    }

    public static func undo(
        _ undo: NativeOccurrenceUndo?, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        switch undo {
        case .override(let id, let slot, let previous):
            let plan = try plan(id, in: read.ledger)
            var overrides = plan.overrides.filter { $0.key.slot != slot }
            if let previous { overrides.append(previous) }
            return try command(
                replacing(plan, overrides: overrides), original: plan, action: "undo", read: read, stamp: stamp)
        case .unlink(let id, let coverage): return try retire(coverage, plan: id, read: read, stamp: stamp)
        case nil: throw DomainValidationError.invalidState("nothing to undo")
        }
    }

    static func retire(
        _ id: EntityID<PaidCoverage>, plan planID: EntityID<RepeatingPayment>, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(planID, in: read.ledger)
        guard let link = plan.coverage.first(where: { $0.id == id }), link.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.conflict
        }
        let retired = try PaidCoverage(
            id: link.id,
            metadata: RecordMetadata(
                spaceID: read.ledger.spaceID, revision: link.metadata.revision, createdAt: link.metadata.createdAt,
                updatedAt: stamp.instant, state: .trashed(removedAt: stamp.instant)),
            obligation: link.obligation, actualComponent: link.actualComponent, amounts: link.amounts)
        let next = try replacing(plan, coverage: plan.coverage.map { $0.id == id ? retired : $0 })
        return try command(next, original: plan, action: "unlink", read: read, stamp: stamp)
    }

    // swiftlint:disable:next function_parameter_count
    static func changeOverride(
        _ value: CalendarOverride, of occurrence: NativeOccurrence, plan: RepeatingPaymentPlan, action: String,
        read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let previous = plan.overrides.first { $0.key.slot == occurrence.slot }
        let overrides = plan.overrides.filter { $0.key.slot != occurrence.slot } + [value]
        let prepared = try command(
            replacing(plan, overrides: overrides), original: plan, action: action, read: read, stamp: stamp)
        return .init(
            command: prepared.command, expectedBasis: prepared.expectedBasis,
            undo: .override(plan: plan.payment.id, slot: occurrence.slot, previous: previous))
    }

    // swiftlint:disable:next function_parameter_count
    static func covering(
        _ occurrence: NativeOccurrence, with component: EventComponent, amount: Money, plan: RepeatingPaymentPlan,
        stamp: NativeOccurrenceStamp, read: FinancialEngineRead
    ) throws -> (plan: RepeatingPaymentPlan, coverage: EntityID<PaidCoverage>) {
        let space = read.ledger.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: stamp.instant)
        let existing = plan.occurrences.first { $0.key.slot == occurrence.slot }
        var obligations = plan.obligations
        let obligationID: EntityID<Obligation>
        if case .obligation(let reference)? = existing?.outcome {
            obligationID = reference.id
            if occurrence.payments.isEmpty, let index = obligations.firstIndex(where: { $0.id == reference.id }),
                obligations[index].terms.due != occurrence.amount
                    || obligations[index].terms.dueDate != occurrence.dueDate
            {
                let old = obligations[index]
                obligations[index] = try Obligation(
                    id: old.id, metadata: old.metadata,
                    terms: .init(
                        direction: old.terms.direction, due: occurrence.amount, dueDate: occurrence.dueDate,
                        owner: old.terms.owner))
            }
        } else {
            let added = try Obligation(
                metadata: metadata,
                terms: .init(direction: plan.payment.direction, due: occurrence.amount, dueDate: occurrence.dueDate))
            obligations.append(added)
            obligationID = added.id
        }
        let reference = ScopedReference<Obligation>(spaceID: space, id: obligationID)
        let accepted = try Occurrence(
            id: existing?.id ?? EntityID(), metadata: existing?.metadata ?? metadata,
            key: existing?.key ?? occurrence.key, outcome: .obligation(reference))
        let link = try PaidCoverage(
            metadata: metadata, obligation: reference,
            actualComponent: .init(spaceID: space, id: component.id),
            amounts: .init(obligationMoney: amount, actualMoney: amount))
        let next = try replacing(
            plan, occurrences: upserting(accepted, in: plan.occurrences), obligations: obligations,
            coverage: plan.coverage + [link])
        return (next, link.id)
    }

}
