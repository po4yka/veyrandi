public import Foundation
public import VeyrandiCore

public struct NativeLifeRecordLink: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let component: EntityID<EventComponent>
    public var id: EntityID<EventComponent> { component }

    public init(event: EntityID<LedgerEvent>, component: EntityID<EventComponent>) {
        self.event = event
        self.component = component
    }
}

public struct NativeJobTerms: Hashable, Sendable, Identifiable {
    public let id: EntityID<PayTerms>
    public var starts: FinancialDate
    public var definition: PayDefinition
    public var referenceHours: ExactDecimal?

    public init(
        id: EntityID<PayTerms> = .init(), starts: FinancialDate, definition: PayDefinition,
        referenceHours: ExactDecimal? = nil
    ) {
        self.id = id
        self.starts = starts
        self.definition = definition
        self.referenceHours = referenceHours
    }
}

public struct NativeShiftDetails: Hashable, Sendable {
    public var day: FinancialDate
    public var startedAt: Date
    public var endedAt: Date
    public var unpaidBreakSeconds: TimeInterval
    public var overtimeSeconds: ExactDecimal
    public var pieces: ExactDecimal
    public var fixedPeriods: ExactDecimal

    public init(
        day: FinancialDate, startedAt: Date, endedAt: Date, unpaidBreakSeconds: TimeInterval = 0,
        overtimeSeconds: ExactDecimal = .zero, pieces: ExactDecimal = .zero, fixedPeriods: ExactDecimal = .zero
    ) {
        self.day = day
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.unpaidBreakSeconds = unpaidBreakSeconds
        self.overtimeSeconds = overtimeSeconds
        self.pieces = pieces
        self.fixedPeriods = fixedPeriods
    }

    public static func seconds(minutes: ExactDecimal) -> TimeInterval {
        minutes.doubleApproximation * 60
    }
}

public struct NativeShiftCorrection: Hashable, Sendable {
    public let previous: NativeShiftDetails
    public let correctedAt: Date

    public init(previous: NativeShiftDetails, correctedAt: Date) {
        self.previous = previous
        self.correctedAt = correctedAt
    }
}

public struct NativeShift: Hashable, Sendable, Identifiable {
    public let id: EntityID<Shift>
    public var details: NativeShiftDetails
    public var corrections: [NativeShiftCorrection]
    public var removedAt: Date?

    public init(
        id: EntityID<Shift> = .init(), details: NativeShiftDetails, corrections: [NativeShiftCorrection] = [],
        removedAt: Date? = nil
    ) {
        self.id = id
        self.details = details
        self.corrections = corrections
        self.removedAt = removedAt
    }
}

public struct NativeJob: Hashable, Sendable, Identifiable {
    public let id: EntityID<Job>
    public var name: String
    public var currency: Currency
    public var terms: [NativeJobTerms]
    public var shifts: [NativeShift]
    public var receipts: [NativeLifeRecordLink]
    public var archived: Bool
    public let createdAt: Date

    public init(
        id: EntityID<Job> = .init(), name: String, currency: Currency, terms: [NativeJobTerms] = [],
        shifts: [NativeShift] = [], receipts: [NativeLifeRecordLink] = [], archived: Bool = false, createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.currency = currency
        self.terms = terms.sorted { $0.starts < $1.starts }
        self.shifts = shifts
        self.receipts = receipts
        self.archived = archived
        self.createdAt = createdAt
    }

    public func terms(on day: FinancialDate) -> NativeJobTerms? { terms.last { $0.starts <= day } }

    public var activeShifts: [NativeShift] {
        shifts.filter { $0.removedAt == nil }.sorted { $0.details.startedAt > $1.details.startedAt }
    }
}

public enum NativeShiftProblem: Hashable, Sendable {
    case span
    case unpaidBreak
    case noTerms
    case quantities
    case overtime
    case overlap
}
