import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeOccurrenceStamp: Hashable, Sendable {
    public let operationID: UUID
    public let deviceID: UUID
    public let instant: Date
    public init(operationID: UUID, deviceID: UUID, instant: Date) {
        self.operationID = operationID; self.deviceID = deviceID; self.instant = instant
    }
}

/// How to take one change back. Approve and Record have none: the user moves their record to Trash.
public enum NativeOccurrenceUndo: Hashable, Sendable {
    case override(plan: EntityID<RepeatingPayment>, slot: FinancialDate, previous: CalendarOverride?)
    case unlink(plan: EntityID<RepeatingPayment>, coverage: EntityID<PaidCoverage>)
}

public struct NativeOccurrencePrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let undo: NativeOccurrenceUndo?
}

public struct NativeRepeatingPaymentInput: Hashable, Sendable {
    public var id = EntityID<RepeatingPayment>()
    public var spaceID: SpaceID
    public var name: String
    public var amount: Money
    public var isEstimate: Bool
    public var account: ScopedReference<AccountUnit>
    public var category: ScopedReference<VeyrandiCore.Category>?
    public var note: String?
    public var schedule: RecurrenceSchedule
    public var missingDay: MissingDayPolicy
    public var start: FinancialDate
    public var timeZoneIdentifier: String

    public init(
        spaceID: SpaceID, name: String, amount: Money, isEstimate: Bool, account: ScopedReference<AccountUnit>,
        category: ScopedReference<VeyrandiCore.Category>?, note: String?, schedule: RecurrenceSchedule,
        missingDay: MissingDayPolicy, start: FinancialDate, timeZoneIdentifier: String
    ) {
        self.spaceID = spaceID; self.name = name; self.amount = amount; self.isEstimate = isEstimate
        self.account = account; self.category = category; self.note = note; self.schedule = schedule
        self.missingDay = missingDay; self.start = start; self.timeZoneIdentifier = timeZoneIdentifier
    }
}

/// Builds each change of a repeating payment as one ledger command. A record and the payment that it settles are in
/// the same command, so a failed save leaves neither of them.
public enum NativeOccurrenceCommands {
    /// A rule without an end date keeps this schedule length. Saving later terms starts a new length.
    private static let scheduleDays = 3650

    public static func save(
        _ input: NativeRepeatingPaymentInput, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        guard !read.ledger.planning.repeatingPayments.contains(where: { $0.payment.id == input.id }) else {
            throw DomainValidationError.conflict
        }
        try requireAccountCurrency(input, in: read.ledger)
        let metadata = try RecordMetadata(spaceID: input.spaceID, createdAt: stamp.instant)
        let terms = try newTerms(input, metadata: metadata)
        let rule = try RecurrenceRule(
            metadata: metadata, name: input.name,
            terms: [.init(spaceID: input.spaceID, id: terms.recurrence.terms.id)])
        let plan = try RepeatingPaymentPlan(
            payment: .init(
                id: input.id, metadata: metadata, rule: .init(spaceID: input.spaceID, id: rule.id)),
            rule: rule, terms: [terms])
        return try command(plan, original: nil, action: "save", read: read, stamp: stamp)
    }

    /// The current values of a rule for its edit form.
    public static func editInput(
        _ id: EntityID<RepeatingPayment>, in book: LedgerBook
    ) throws -> NativeRepeatingPaymentInput {
        let plan = try plan(id, in: book)
        let current = try latest(plan)
        let recurrence = current.recurrence.terms
        var input = NativeRepeatingPaymentInput(
            spaceID: book.spaceID, name: plan.rule.name, amount: current.amount, isEstimate: current.isEstimate,
            account: current.account, category: current.category, note: current.note,
            schedule: recurrence.settings.schedule, missingDay: recurrence.settings.missingDay,
            start: recurrence.effective.start, timeZoneIdentifier: recurrence.settings.clock.timeZoneIdentifier)
        input.id = id
        return input
    }

    /// Earlier payments keep their amount. From `input.start` the rule uses the new values. A start on or before
    /// the current terms replaces them, because no earlier slot stays on them.
    public static func saveThisAndLater(
        _ input: NativeRepeatingPaymentInput, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(input.id, in: read.ledger)
        let current = try latest(plan)
        let old = current.recurrence.terms
        try requireAccountCurrency(input, in: read.ledger)
        try requireNoPartPaidPayment(of: plan, from: input)
        guard plan.payment.lastDay.map({ input.start <= $0 }) ?? true else {
            throw DomainValidationError.invalidValue("repeating payment start")
        }
        let metadata = try RecordMetadata(spaceID: input.spaceID, createdAt: stamp.instant)
        var terms = plan.terms
        var references = plan.rule.terms
        let added: RepeatingPaymentTerms
        if input.start <= old.effective.start {
            guard input.start == old.effective.start else {
                throw DomainValidationError.invalidValue("repeating payment start")
            }
            added = try newTerms(input, metadata: old.metadata, id: old.id, end: old.effective.end, pauses: old.pauses)
            terms.removeAll { $0.recurrence.terms.id == old.id }
        } else {
            let end = try input.start.adding(days: -1)
            terms = try terms.map {
                $0.recurrence.terms.id == old.id ? try ended(current, on: end) : $0
            }
            // A pause that reaches this date goes on. One with no end date keeps going to the end of the new terms.
            let last = try plan.payment.lastDay ?? input.start.adding(days: scheduleDays)
            let pauses = try old.pauses.compactMap { pause -> FinancialDateRange? in
                guard pause.end >= input.start else { return nil }
                return try FinancialDateRange(
                    start: max(pause.start, input.start), end: pause.end == old.effective.end ? last : min(pause.end, last))
            }
            added = try newTerms(input, metadata: metadata, end: last, pauses: pauses)
            references.append(.init(spaceID: input.spaceID, id: added.recurrence.terms.id))
        }
        terms.append(added)
        let rule = try RecurrenceRule(
            id: plan.rule.id, metadata: plan.rule.metadata, name: input.name, terms: references)
        let next = try replacing(
            plan, rule: rule, terms: terms, overrides: plan.overrides.filter { $0.key.slot < input.start })
        return try command(next, original: plan, action: "edit", read: read, stamp: stamp)
    }

    public static func pause(
        _ id: EntityID<RepeatingPayment>, from start: FinancialDate, through end: FinancialDate?,
        read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(id, in: read.ledger)
        let lastDay = try latest(plan).recurrence.terms.effective.end
        let pause = try FinancialDateRange(start: start, end: end ?? lastDay)
        guard pause.start <= lastDay, pause.end <= lastDay else {
            throw DomainValidationError.outOfRange("pause outside terms")
        }
        var changed = false
        let terms = try plan.terms.map { value -> RepeatingPaymentTerms in
            let old = value.recurrence.terms
            let first = max(pause.start, old.effective.start)
            let last = min(pause.end, old.effective.end)
            guard first <= last else { return value }
            guard old.pauses.allSatisfy({ $0.end < first || $0.start > last }) else {
                throw DomainValidationError.invalidState("repeating payment pause")
            }
            changed = true
            return try withRecurrence(
                value, effective: old.effective, pauses: old.pauses + [try FinancialDateRange(start: first, end: last)])
        }
        guard changed else { throw DomainValidationError.outOfRange("pause outside terms") }
        return try command(
            replacing(plan, terms: terms), original: plan, action: "pause", read: read, stamp: stamp)
    }

    /// Slots from `day` return. A pause that had not started goes away. Paused slots stay out: no backlog.
    public static func resume(
        _ id: EntityID<RepeatingPayment>, on day: FinancialDate, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(id, in: read.ledger)
        let previous = try day.adding(days: -1)
        var changed = false
        let terms = try plan.terms.map { value -> RepeatingPaymentTerms in
            let old = value.recurrence.terms
            // Terms after the last day stay paused: they make no payment.
            if let end = plan.payment.lastDay, old.effective.start > end { return value }
            let pauses = try old.pauses.compactMap { pause -> FinancialDateRange? in
                if pause.end < day { return pause }
                if pause.start >= day { return nil }
                return try FinancialDateRange(start: pause.start, end: previous)
            }
            guard pauses != old.pauses else { return value }
            changed = true
            return try withRecurrence(value, effective: old.effective, pauses: pauses)
        }
        guard changed else { throw DomainValidationError.invalidState("repeating payment resume") }
        return try command(
            replacing(plan, terms: terms), original: plan, action: "resume", read: read, stamp: stamp)
    }

    /// `last` is the last allowed day, inclusive.
    public static func end(
        _ id: EntityID<RepeatingPayment>, after last: FinancialDate, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(id, in: read.ledger)
        let usable = plan.terms.filter { $0.recurrence.terms.effective.start <= last }
        guard
            let final = usable.max(by: { $0.recurrence.terms.effective.start < $1.recurrence.terms.effective.start }),
            !isAfterLastDay(final, in: plan)
        else { throw DomainValidationError.invalidValue("repeating payment end") }
        // Terms stay in the plan. Terms that a later edit added shrink to one paused day, so they make no payment.
        let terms = try plan.terms.map { value -> RepeatingPaymentTerms in
            let start = value.recurrence.terms.effective.start
            guard start <= last else {
                let day = try FinancialDateRange(start: start, end: start)
                return try withRecurrence(value, effective: day, pauses: [day])
            }
            return value.recurrence.terms.id == final.recurrence.terms.id ? try ended(value, on: last) : value
        }
        let payment = try RepeatingPayment(
            id: plan.payment.id, metadata: plan.payment.metadata, rule: plan.payment.rule, lastDay: last)
        let next = try replacing(
            plan, payment: payment, terms: terms, overrides: plan.overrides.filter { $0.key.slot <= last })
        return try command(next, original: plan, action: "end", read: read, stamp: stamp)
    }

    public static func skip(
        _ occurrence: NativeOccurrence, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.payments.isEmpty, occurrence.status != .skipped else {
            throw DomainValidationError.invalidState("skip of a paid payment")
        }
        return try changeOverride(
            CalendarOverride(key: occurrence.key, skipped: true), of: occurrence, plan: plan, action: "skip",
            read: read, stamp: stamp)
    }

    public static func postpone(
        _ occurrence: NativeOccurrence, to date: FinancialDate, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.isOpen, date > occurrence.dueDate else {
            throw DomainValidationError.invalidValue("postponed date")
        }
        let previous = plan.overrides.first { $0.key.slot == occurrence.slot }
        return try changeOverride(
            CalendarOverride(key: occurrence.key, dueDate: date, amount: previous?.amount), of: occurrence,
            plan: plan, action: "postpone", read: read, stamp: stamp)
    }

    /// This payment only: a new amount, or a later due date. The rule and its other payments stay.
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

    /// Saves the planned amount as one record on the due date. A due payment with a fixed amount only.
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

    /// Saves a record for all or part of what is still planned. Record early uses today as `day`.
    public static func record(
        _ occurrence: NativeOccurrence, amount: Money, on day: FinancialDate, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.isOpen, amount.amount <= occurrence.remaining.amount else {
            throw DomainValidationError.outOfRange("recorded payment")
        }
        let event = try record(occurrence, plan: plan, amount: amount, on: day, read: read, stamp: stamp)
        let component = try require(event.components.first)
        let next = try covering(occurrence, with: component, amount: amount, plan: plan, stamp: stamp, read: read)
        return try command(next.plan, original: plan, event: event, action: "record", read: read, stamp: stamp)
    }

    /// Adds no record and moves no balance.
    public static func link(
        _ occurrence: NativeOccurrence, record: EntityID<LedgerEvent>, amount: Money, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(occurrence.plan, in: read.ledger)
        guard occurrence.isOpen, amount.amount <= occurrence.remaining.amount,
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

    // MARK: - Parts

    private static func retire(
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

    private static func changeOverride(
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

    private static func covering(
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
            // With nothing paid, the obligation follows a change to this payment.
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
                terms: .init(direction: .payable, due: occurrence.amount, dueDate: occurrence.dueDate))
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

    private static func record(
        _ occurrence: NativeOccurrence, plan: RepeatingPaymentPlan, amount: Money, on day: FinancialDate,
        read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> LedgerEvent {
        let book = read.ledger
        let terms = try require(plan.terms.first { $0.recurrence.terms.id == occurrence.key.terms.id })
        guard let unit = book.units.first(where: { $0.id == terms.account.id && $0.metadata.state.isActive }) else {
            throw DomainValidationError.missingReference("repeating payment account")
        }
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: stamp.instant)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: amount)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: amount.negated())
        let splits = try terms.category.map {
            [try ClassificationSplit(metadata: metadata, component: reference, amount: amount, category: $0)]
        }
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [movement], classifications: splits ?? [],
                annotations: .init(note: terms.note ?? plan.rule.name)))
    }

    private static func command(
        _ next: RepeatingPaymentPlan, original: RepeatingPaymentPlan?, event: LedgerEvent? = nil, action: String,
        read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let target = LedgerEntityReference.repeatingPayment(
            .init(spaceID: read.ledger.spaceID, id: next.payment.id))
        let expected = original.map { [ExpectedLedgerRevision(target: target, revision: $0.payment.metadata.revision)] }
        let payload = [
            action, next.payment.id.rawValue.uuidString, stamp.deviceID.uuidString,
            event?.id.rawValue.uuidString ?? "", String(stamp.instant.timeIntervalSinceReferenceDate),
            String(describing: next.overrides.count), String(next.coverage.count), String(next.occurrences.count),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(
                operationID: stamp.operationID, payloadDigest: digest, expectedRevisions: expected ?? []),
            operations: (event.map { [.event($0)] } ?? []) + [.repeatingPayment(next)],
            authorDeviceID: stamp.deviceID)
        // The ledger checks the whole result now, so the form can show a failure before it saves.
        _ = try read.ledger.applying(command, at: stamp.instant)
        return .init(command: command, expectedBasis: read.basis, undo: nil)
    }

    /// A part-paid payment finishes in its own currency, so a new currency starts after it.
    private static func requireNoPartPaidPayment(
        of plan: RepeatingPaymentPlan, from input: NativeRepeatingPaymentInput
    ) throws {
        for occurrence in plan.occurrences where occurrence.key.slot >= input.start {
            guard case .obligation(let reference) = occurrence.outcome,
                let obligation = plan.obligations.first(where: { $0.id == reference.id }),
                obligation.terms.due.currency != input.amount.currency
            else { continue }
            // A trashed record can come back, so its link counts too.
            guard
                !plan.coverage.contains(where: {
                    $0.obligation.id == reference.id && $0.metadata.state.hasFinancialEffect
                })
            else { throw DomainValidationError.currencyMismatch }
        }
    }

    /// Terms that an earlier End shrank. They hold no schedule to go back to, so an End cannot pass them.
    private static func isAfterLastDay(_ value: RepeatingPaymentTerms, in plan: RepeatingPaymentPlan) -> Bool {
        guard let last = plan.payment.lastDay else { return false }
        return value.recurrence.terms.effective.start > last
    }

    private static func requireAccountCurrency(_ input: NativeRepeatingPaymentInput, in book: LedgerBook) throws {
        guard let unit = book.units.first(where: { $0.id == input.account.id }) else {
            throw DomainValidationError.missingReference("repeating payment account")
        }
        try input.amount.require(currency: unit.currency)
    }

    private static func plan(_ id: EntityID<RepeatingPayment>, in book: LedgerBook) throws -> RepeatingPaymentPlan {
        guard let plan = book.planning.repeatingPayments.first(where: { $0.payment.id == id }) else {
            throw DomainValidationError.missingReference("repeating payment")
        }
        return plan
    }

    private static func latest(_ plan: RepeatingPaymentPlan) throws -> RepeatingPaymentTerms {
        try require(plan.currentTerms)
    }

    private static func require<Value>(_ value: Value?) throws -> Value {
        guard let value else { throw DomainValidationError.missingReference("repeating payment value") }
        return value
    }

    private static func newTerms(
        _ input: NativeRepeatingPaymentInput, metadata: RecordMetadata, id: EntityID<RecurrenceTerms> = .init(),
        end: FinancialDate? = nil, pauses: [FinancialDateRange] = []
    ) throws -> RepeatingPaymentTerms {
        let clock = try ScheduleClock(timeZoneIdentifier: input.timeZoneIdentifier)
        let last = try end ?? input.start.adding(days: scheduleDays)
        let recurrence = try RecurrenceTerms(
            id: id, metadata: metadata, effective: .init(start: input.start, end: last),
            settings: .init(schedule: input.schedule, clock: clock, missingDay: input.missingDay),
            pauses: pauses.filter { $0.end <= last })
        return try .init(
            recurrence: .init(terms: recurrence, anchor: input.start), amount: input.amount,
            isEstimate: input.isEstimate, account: input.account, category: input.category,
            note: input.note?.isEmpty == true ? nil : input.note)
    }

    private static func ended(_ value: RepeatingPaymentTerms, on last: FinancialDate) throws -> RepeatingPaymentTerms {
        let effective = try FinancialDateRange(start: value.recurrence.terms.effective.start, end: last)
        let pauses = try value.recurrence.terms.pauses.compactMap { pause -> FinancialDateRange? in
            guard pause.start <= last else { return nil }
            return try FinancialDateRange(start: pause.start, end: min(pause.end, last))
        }
        return try withRecurrence(value, effective: effective, pauses: pauses)
    }

    private static func withRecurrence(
        _ value: RepeatingPaymentTerms, effective: FinancialDateRange, pauses: [FinancialDateRange]
    ) throws -> RepeatingPaymentTerms {
        let old = value.recurrence.terms
        return try .init(
            recurrence: .init(
                terms: .init(
                    id: old.id, metadata: old.metadata, effective: effective, settings: old.settings, pauses: pauses),
                anchor: value.recurrence.anchor),
            amount: value.amount, isEstimate: value.isEstimate, account: value.account, category: value.category,
            note: value.note)
    }

    private static func swap(
        _ value: RepeatingPaymentTerms, in plan: RepeatingPaymentPlan
    ) -> [RepeatingPaymentTerms] {
        plan.terms.map { $0.recurrence.terms.id == value.recurrence.terms.id ? value : $0 }
    }

    private static func upserting(_ value: Occurrence, in list: [Occurrence]) -> [Occurrence] {
        list.contains { $0.id == value.id } ? list.map { $0.id == value.id ? value : $0 } : list + [value]
    }

    private static func replacing(
        _ plan: RepeatingPaymentPlan, payment: RepeatingPayment? = nil, rule: RecurrenceRule? = nil,
        terms: [RepeatingPaymentTerms]? = nil, overrides: [CalendarOverride]? = nil,
        occurrences: [Occurrence]? = nil, obligations: [Obligation]? = nil, coverage: [PaidCoverage]? = nil
    ) throws -> RepeatingPaymentPlan {
        try .init(
            payment: payment ?? plan.payment, rule: rule ?? plan.rule, terms: terms ?? plan.terms,
            overrides: overrides ?? plan.overrides, occurrences: occurrences ?? plan.occurrences,
            obligations: obligations ?? plan.obligations, coverage: coverage ?? plan.coverage)
    }
}
