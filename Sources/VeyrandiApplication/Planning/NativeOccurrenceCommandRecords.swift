import Foundation
import VeyrandiCore

extension NativeOccurrenceCommands {
    // swiftlint:disable:next function_parameter_count
    static func record(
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
        let direction = plan.payment.direction
        let component = try EventComponent(metadata: metadata, purpose: direction.purpose, amount: amount)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit,
            amount: direction == .payable ? amount.negated() : amount)
        let splits = try terms.category.map {
            [try ClassificationSplit(metadata: metadata, component: reference, amount: amount, category: $0)]
        }
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: stamp.instant),
            content: .init(
                components: [component], movements: [movement], classifications: splits ?? [],
                annotations: .init(note: terms.note ?? plan.rule.name)))
    }

    // swiftlint:disable:next function_parameter_count
    static func command(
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
        let digest = try CommandFingerprint.digest(payload)
        let command = try LedgerCommand(
            identity: .init(
                operationID: stamp.operationID, payloadDigest: digest, expectedRevisions: expected ?? []),
            operations: (event.map { [.event($0)] } ?? []) + [.repeatingPayment(next)],
            authorDeviceID: stamp.deviceID)
        _ = try read.ledger.applying(command, at: stamp.instant)
        return .init(command: command, expectedBasis: read.basis, undo: nil)
    }

    static func requireNoPartPaidPayment(
        of plan: RepeatingPaymentPlan, from input: NativeRepeatingPaymentInput
    ) throws {
        for occurrence in plan.occurrences where occurrence.key.slot >= input.start {
            guard case .obligation(let reference) = occurrence.outcome,
                let obligation = plan.obligations.first(where: { $0.id == reference.id }),
                obligation.terms.due.currency != input.amount.currency
            else { continue }
            guard
                !plan.coverage.contains(where: {
                    $0.obligation.id == reference.id && $0.metadata.state.hasFinancialEffect
                })
            else { throw DomainValidationError.currencyMismatch }
        }
    }

    static func isAfterLastDay(_ value: RepeatingPaymentTerms, in plan: RepeatingPaymentPlan) -> Bool {
        guard let last = plan.payment.lastDay else { return false }
        return value.recurrence.terms.effective.start > last
    }

    static func requireAccountCurrency(_ input: NativeRepeatingPaymentInput, in book: LedgerBook) throws {
        guard let unit = book.units.first(where: { $0.id == input.account.id }) else {
            throw DomainValidationError.missingReference("repeating payment account")
        }
        try input.amount.require(currency: unit.currency)
    }

    static func requireCategoryFits(_ input: NativeRepeatingPaymentInput, in book: LedgerBook) throws {
        guard let id = input.category?.id, let category = book.catalog.categories.first(where: { $0.id == id })
        else { return }
        let side: TransferDirection = input.direction == .payable ? .outgoing : .incoming
        guard category.applicability.permits(input.direction.purpose, direction: side) else {
            throw DomainValidationError.invalidValue("repeating payment category")
        }
    }

    static func plan(_ id: EntityID<RepeatingPayment>, in book: LedgerBook) throws -> RepeatingPaymentPlan {
        guard let plan = book.planning.repeatingPayments.first(where: { $0.payment.id == id }) else {
            throw DomainValidationError.missingReference("repeating payment")
        }
        return plan
    }

    static func latest(_ plan: RepeatingPaymentPlan) throws -> RepeatingPaymentTerms {
        try require(plan.currentTerms)
    }

    static func require<Value>(_ value: Value?) throws -> Value {
        guard let value else { throw DomainValidationError.missingReference("repeating payment value") }
        return value
    }

    static func newTerms(
        _ input: NativeRepeatingPaymentInput, metadata: RecordMetadata, id: EntityID<RecurrenceTerms> = .init(),
        end: FinancialDate? = nil, pauses: [FinancialDateRange] = []
    ) throws -> RepeatingPaymentTerms {
        let clock = try ScheduleClock(timeZoneIdentifier: input.timeZoneIdentifier)
        let last = try end ?? (input.repeats ? input.start.adding(days: scheduleDays) : input.start)
        let recurrence = try RecurrenceTerms(
            id: id, metadata: metadata, effective: .init(start: input.start, end: last),
            settings: .init(schedule: input.schedule, clock: clock, missingDay: input.missingDay),
            pauses: pauses.filter { $0.end <= last })
        return try .init(
            recurrence: .init(terms: recurrence, anchor: input.start), amount: input.amount,
            isEstimate: input.isEstimate, account: input.account, category: input.category,
            note: input.note?.isEmpty == true ? nil : input.note)
    }

    static func ended(_ value: RepeatingPaymentTerms, on last: FinancialDate) throws -> RepeatingPaymentTerms {
        let effective = try FinancialDateRange(start: value.recurrence.terms.effective.start, end: last)
        let pauses = try value.recurrence.terms.pauses.compactMap { pause -> FinancialDateRange? in
            guard pause.start <= last else { return nil }
            return try FinancialDateRange(start: pause.start, end: min(pause.end, last))
        }
        return try withRecurrence(value, effective: effective, pauses: pauses)
    }

    static func withRecurrence(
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

    static func swap(
        _ value: RepeatingPaymentTerms, in plan: RepeatingPaymentPlan
    ) -> [RepeatingPaymentTerms] {
        plan.terms.map { $0.recurrence.terms.id == value.recurrence.terms.id ? value : $0 }
    }

    static func upserting(_ value: Occurrence, in list: [Occurrence]) -> [Occurrence] {
        list.contains { $0.id == value.id } ? list.map { $0.id == value.id ? value : $0 } : list + [value]
    }

    // swiftlint:disable:next function_parameter_count
    static func replacing(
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
