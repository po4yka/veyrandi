import Foundation
import VeyrandiApplication
import VeyrandiCore

struct LifeWireRecordLink: Codable {
    let event: UUID
    let component: UUID

    init(_ value: NativeLifeRecordLink) { event = value.event.rawValue; component = value.component.rawValue }
    func value() -> NativeLifeRecordLink { .init(event: .init(event), component: .init(component)) }
}

struct LifeWireJobTerms: Codable {
    let id: UUID
    let starts: LedgerWireDay
    let basis: String
    let amount: PurchaseWireMoney
    let unitName: String?
    let overtimeMultiplier: String
    let deductionRate: String
    let referenceHours: String?

    init(_ value: NativeJobTerms) {
        id = value.id.rawValue; starts = .init(value.starts)
        overtimeMultiplier = value.definition.adjustments.overtimeMultiplier.canonicalString
        deductionRate = value.definition.adjustments.userDeductionRate.canonicalString
        referenceHours = value.referenceHours?.canonicalString
        switch value.definition.basis {
        case .hourly(let money): basis = "hourly"; amount = .init(money); unitName = nil
        case .fixed(let money): basis = "fixed"; amount = .init(money); unitName = nil
        case .piece(let money, let name): basis = "piece"; amount = .init(money); unitName = name
        }
    }

    func value() throws -> NativeJobTerms {
        let money = try amount.value()
        let basis: PayBasis
        switch (self.basis, unitName) {
        case ("hourly", nil): basis = .hourly(money)
        case ("fixed", nil): basis = .fixed(money)
        case ("piece", let name?): basis = .piece(money, unitName: name)
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: .init(id), starts: starts.value(),
            definition: .init(
                basis: basis,
                adjustments: .init(
                    overtimeMultiplier: ExactDecimal(overtimeMultiplier), userDeductionRate: ExactDecimal(deductionRate)
                )),
            referenceHours: referenceHours.map { try ExactDecimal($0) })
    }
}

struct LifeWireShiftDetails: Codable {
    let day: LedgerWireDay
    let startedAt: Date
    let endedAt: Date
    let unpaidBreakSeconds: TimeInterval
    let overtimeSeconds: String
    let pieces: String
    let fixedPeriods: String

    init(_ value: NativeShiftDetails) {
        day = .init(value.day); startedAt = value.startedAt; endedAt = value.endedAt
        unpaidBreakSeconds = value.unpaidBreakSeconds; overtimeSeconds = value.overtimeSeconds.canonicalString
        pieces = value.pieces.canonicalString; fixedPeriods = value.fixedPeriods.canonicalString
    }

    func value() throws -> NativeShiftDetails {
        try .init(
            day: day.value(), startedAt: startedAt, endedAt: endedAt, unpaidBreakSeconds: unpaidBreakSeconds,
            overtimeSeconds: ExactDecimal(overtimeSeconds), pieces: ExactDecimal(pieces),
            fixedPeriods: ExactDecimal(fixedPeriods))
    }
}

struct LifeWireShiftCorrection: Codable {
    let previous: LifeWireShiftDetails
    let correctedAt: Date
}

struct LifeWireShift: Codable {
    let id: UUID
    let details: LifeWireShiftDetails
    let corrections: [LifeWireShiftCorrection]
    let removedAt: Date?

    init(_ value: NativeShift) {
        id = value.id.rawValue; details = .init(value.details); removedAt = value.removedAt
        corrections = value.corrections.map { .init(previous: .init($0.previous), correctedAt: $0.correctedAt) }
    }

    func value() throws -> NativeShift {
        try .init(
            id: .init(id), details: details.value(),
            corrections: corrections.map { try .init(previous: $0.previous.value(), correctedAt: $0.correctedAt) },
            removedAt: removedAt)
    }
}

struct LifeWireJob: Codable {
    let id: UUID
    let name: String
    let currency: String
    let terms: [LifeWireJobTerms]
    let shifts: [LifeWireShift]
    let receipts: [LifeWireRecordLink]
    let archived: Bool
    let createdAt: Date

    init(_ value: NativeJob) {
        id = value.id.rawValue; name = value.name; currency = value.currency.code
        terms = value.terms.map(LifeWireJobTerms.init); shifts = value.shifts.map(LifeWireShift.init)
        receipts = value.receipts.map(LifeWireRecordLink.init); archived = value.archived; createdAt = value.createdAt
    }

    func value() throws -> NativeJob {
        try .init(
            id: .init(id), name: name, currency: Currency(code: currency), terms: terms.map { try $0.value() },
            shifts: shifts.map { try $0.value() }, receipts: receipts.map { $0.value() }, archived: archived,
            createdAt: createdAt)
    }
}

struct LifeWireHabitOccurrence: Codable {
    let id: UUID
    let slot: LedgerWireDay
    let outcome: String
    let estimate: PurchaseWireMoney?
    let actual: UUID?

    init(_ value: NativeHabitOccurrence) {
        id = value.id.rawValue; slot = .init(value.slot)
        switch value.outcome {
        case .avoided(let money): outcome = "avoided"; estimate = money.map(PurchaseWireMoney.init); actual = nil
        case .consumed(let event): outcome = "consumed"; estimate = nil; actual = event?.rawValue
        }
    }

    func value() throws -> NativeHabitOccurrence {
        let result: NativeHabitOutcome
        switch (outcome, estimate, actual) {
        case ("avoided", let money, nil): result = .avoided(estimate: try money?.value())
        case ("consumed", nil, let event): result = .consumed(actual: event.map { .init($0) })
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(id: .init(id), slot: slot.value(), outcome: result)
    }
}

struct LifeWireHabit: Codable {
    let id: UUID
    let recurrence: UUID
    let recurrenceTerms: UUID
    let name: String
    let schedule: LedgerWireRecurrenceSchedule
    let starts: LedgerWireDay
    let ends: LedgerWireDay?
    let currency: String
    let baseline: PurchaseWireMoney?
    let pauses: [LedgerWireDateRange]
    let occurrences: [LifeWireHabitOccurrence]
    let archived: Bool
    let createdAt: Date

    init(_ value: NativeHabit) {
        id = value.id.rawValue; recurrence = value.recurrence.rawValue
        recurrenceTerms = value.recurrenceTerms.rawValue; name = value.name; schedule = .init(value.schedule)
        starts = .init(value.starts); ends = value.ends.map(LedgerWireDay.init); currency = value.currency.code
        baseline = value.baseline.map(PurchaseWireMoney.init); pauses = value.pauses.map(LedgerWireDateRange.init)
        occurrences = value.occurrences.map(LifeWireHabitOccurrence.init); archived = value.archived
        createdAt = value.createdAt
    }

    func value() throws -> NativeHabit {
        try .init(
            id: .init(id), recurrence: .init(recurrence), recurrenceTerms: .init(recurrenceTerms), name: name,
            schedule: schedule.value(), starts: starts.value(), ends: ends?.value(), currency: Currency(code: currency),
            baseline: baseline?.value(), pauses: pauses.map { try $0.value() },
            occurrences: occurrences.map { try $0.value() }, archived: archived, createdAt: createdAt)
    }
}

struct LifeWireWarranty: Codable {
    let id: UUID
    let starts: LedgerWireDay
    let expires: LedgerWireDay?
    let conditions: String
    let reminderDaysBefore: Int?

    init(_ value: NativeWarranty) {
        id = value.id.rawValue; starts = .init(value.starts); expires = value.expires.map(LedgerWireDay.init)
        conditions = value.conditions; reminderDaysBefore = value.reminderDaysBefore
    }

    func value() throws -> NativeWarranty {
        try .init(
            id: .init(id), starts: starts.value(), expires: expires?.value(), conditions: conditions,
            reminderDaysBefore: reminderDaysBefore)
    }
}

struct LifeWireOwnedItem: Codable {
    let id: UUID
    let name: String
    let quantity: String
    let acquired: LedgerWireDay?
    let lastDay: LedgerWireDay?
    let purchase: LifeWireRecordLink?
    let hoursJob: UUID?
    let warranty: LifeWireWarranty?
    let archived: Bool
    let createdAt: Date

    init(_ value: NativeOwnedItem) {
        id = value.id.rawValue; name = value.name; quantity = value.quantity.canonicalString
        acquired = value.acquired.map(LedgerWireDay.init); lastDay = value.lastDay.map(LedgerWireDay.init)
        purchase = value.purchase.map(LifeWireRecordLink.init)
        hoursJob = value.hoursJob?.rawValue; warranty = value.warranty.map(LifeWireWarranty.init)
        archived = value.archived; createdAt = value.createdAt
    }

    func value() throws -> NativeOwnedItem {
        try .init(
            id: .init(id), name: name, quantity: ExactDecimal(quantity), acquired: acquired?.value(),
            lastDay: lastDay?.value(), purchase: purchase?.value(), hoursJob: hoursJob.map { .init($0) },
            warranty: warranty?.value(), archived: archived, createdAt: createdAt)
    }
}
