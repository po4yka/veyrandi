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
    public var repeats = true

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

public enum NativeOccurrenceCommands {
    static let scheduleDays = 3650

    public static func save(
        _ input: NativeRepeatingPaymentInput, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        guard !read.ledger.planning.repeatingPayments.contains(where: { $0.payment.id == input.id }) else {
            throw DomainValidationError.conflict
        }
        try requireAccountCurrency(input, in: read.ledger)
        let metadata = try RecordMetadata(spaceID: input.spaceID, createdAt: stamp.instant)
        let plan = try newPlan(input, metadata: metadata)
        return try command(plan, original: nil, action: "save", read: read, stamp: stamp)
    }

    static func newPlan(
        _ input: NativeRepeatingPaymentInput, metadata: RecordMetadata, rule ruleID: EntityID<RecurrenceRule> = .init(),
        terms termsID: EntityID<RecurrenceTerms> = .init()
    ) throws -> RepeatingPaymentPlan {
        let terms = try newTerms(input, metadata: metadata, id: termsID)
        let rule = try RecurrenceRule(
            id: ruleID, metadata: metadata, name: input.name,
            terms: [.init(spaceID: input.spaceID, id: terms.recurrence.terms.id)])
        return try RepeatingPaymentPlan(
            payment: .init(
                id: input.id, metadata: metadata, rule: .init(spaceID: input.spaceID, id: rule.id)),
            rule: rule, terms: [terms])
    }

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
        input.repeats = recurrence.effective.start != recurrence.effective.end
        return input
    }

    public static func saveThisAndLater(
        _ input: NativeRepeatingPaymentInput, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(input.id, in: read.ledger)
        let current = try latest(plan)
        let old = current.recurrence.terms
        try requireAccountCurrency(input, in: read.ledger)
        try requireNoPartPaidPayment(of: plan, from: input)
        guard input.repeats || input.start == old.effective.start,
            plan.payment.lastDay.map({ input.start <= $0 }) ?? true
        else {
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
            let last = try plan.payment.lastDay ?? input.start.adding(days: scheduleDays)
            let pauses = try old.pauses.compactMap { pause -> FinancialDateRange? in
                guard pause.end >= input.start else { return nil }
                return try FinancialDateRange(
                    start: max(pause.start, input.start),
                    end: pause.end == old.effective.end ? last : min(pause.end, last))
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

    public static func resume(
        _ id: EntityID<RepeatingPayment>, on day: FinancialDate, read: FinancialEngineRead,
        stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        let plan = try plan(id, in: read.ledger)
        let previous = try day.adding(days: -1)
        var changed = false
        let terms = try plan.terms.map { value -> RepeatingPaymentTerms in
            let old = value.recurrence.terms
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

}
