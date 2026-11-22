public import Foundation
public import VeyrandiCore

/// A confirmed ledger component that a job or an owned item names as its source. The link moves no money.
public struct NativeLifeRecordLink: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let component: EntityID<EventComponent>
    public var id: EntityID<EventComponent> { component }

    public init(event: EntityID<LedgerEvent>, component: EntityID<EventComponent>) {
        self.event = event
        self.component = component
    }
}

/// Dated pay terms. They apply from `starts` until the next terms of the job start.
public struct NativeJobTerms: Hashable, Sendable, Identifiable {
    public let id: EntityID<PayTerms>
    public var starts: FinancialDate
    public var definition: PayDefinition
    /// The stated hours of one fixed period or one piece. Hours for a purchase need it for those bases.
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

/// What a shift states. `day` is the financial day that selects the pay terms.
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
}

/// The values a correction replaced.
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
    /// Oldest first.
    public var corrections: [NativeShiftCorrection]
    /// A removed shift stays in the job and has no effect on the estimate.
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

/// A job: dated pay terms, shifts, and income receipts. An estimate from shifts never changes a receipt or cash.
public struct NativeJob: Hashable, Sendable, Identifiable {
    public let id: EntityID<Job>
    public var name: String
    /// The currency of pay terms and estimates.
    public var currency: Currency
    /// Ordered by start day.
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

    /// The terms that apply on a day.
    public func terms(on day: FinancialDate) -> NativeJobTerms? { terms.last { $0.starts <= day } }

    /// Shifts that count, latest first.
    public var activeShifts: [NativeShift] {
        shifts.filter { $0.removedAt == nil }.sorted { $0.details.startedAt > $1.details.startedAt }
    }
}

/// Why a shift cannot be saved.
public enum NativeShiftProblem: Hashable, Sendable {
    /// The end is not after the start.
    case span
    /// The unpaid break is negative or longer than the shift.
    case unpaidBreak
    /// No pay terms apply on the shift day.
    case noTerms
    /// The hours, pieces, or periods do not match the pay basis of the terms.
    case quantities
    /// Overtime is more than the paid time.
    case overtime
    /// It overlaps another shift of the job.
    case overlap
}

public enum NativeWorkRecords {
    public struct Summary: Hashable, Sendable {
        public let gross: Money
        public let net: Money
        public let paidHours: ExactRational
        /// Income the person confirmed. It is separate from the estimate.
        public let received: Money
        /// Receipts whose source record no longer has an effect.
        public let missingReceipts: Int
        public let shiftCount: Int
    }

    /// The hours of work a purchase takes on the terms of one day.
    public enum PurchaseHours: Hashable, Sendable {
        case hours(ExactRational, netPerHour: ExactQuantity, terms: NativeJobTerms)
        case noTerms
        /// A fixed or piece basis without stated reference hours.
        case noReferenceHours
        case otherCurrency
        /// The terms apply, but the deduction leaves no pay for an hour.
        case noNetPay
    }

    public static func problem(
        _ details: NativeShiftDetails, in job: NativeJob, replacing: EntityID<Shift>? = nil
    ) -> NativeShiftProblem? {
        guard details.endedAt > details.startedAt else { return .span }
        guard
            let timing = try? ShiftTiming(
                startedAt: details.startedAt, endedAt: details.endedAt, unpaidBreakSeconds: details.unpaidBreakSeconds)
        else { return .unpaidBreak }
        guard let terms = job.terms(on: details.day) else { return .noTerms }
        guard fits(details, basis: terms.definition.basis) else { return .quantities }
        guard
            let paid = try? ExactRational(
                numerator: ExactDecimal(integer: timing.paidMilliseconds), denominator: ExactDecimal(integer: 1000)),
            let spare = try? paid.subtracting(ExactRational(details.overtimeSeconds)), !spare.isNegative
        else { return .overtime }
        let overlaps = job.shifts.contains { other in
            other.removedAt == nil && other.id != replacing
                && details.startedAt < other.details.endedAt && other.details.startedAt < details.endedAt
        }
        return overlaps ? .overlap : nil
    }

    private static func fits(_ details: NativeShiftDetails, basis: PayBasis) -> Bool {
        guard !details.overtimeSeconds.isNegative, !details.pieces.isNegative, !details.fixedPeriods.isNegative else {
            return false
        }
        switch basis {
        case .hourly: return !details.pieces.isPositive && !details.fixedPeriods.isPositive
        case .fixed:
            return details.fixedPeriods.isPositive && !details.pieces.isPositive && !details.overtimeSeconds.isPositive
        case .piece:
            return details.pieces.isPositive && !details.fixedPeriods.isPositive && !details.overtimeSeconds.isPositive
        }
    }

    /// The estimate from Core work pay, up to `cutoff`, and the confirmed receipts. A rounded amount is an estimate.
    public static func summary(
        _ job: NativeJob, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> Summary {
        let space = read.basis.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: job.createdAt)
        let jobRecord = try Job(id: job.id, metadata: metadata, name: job.name)
        let jobReference = ScopedReference<Job>(spaceID: space, id: job.id)
        let terms = try coreTerms(job, metadata: metadata, reference: jobReference)
        let entries: [WorkPayEntry] = try job.shifts.filter { $0.removedAt == nil }.map { shift in
            guard let selected = job.terms(on: shift.details.day) else {
                throw DomainValidationError.missingReference("effective pay terms")
            }
            let record = try Shift(
                id: shift.id, metadata: metadata, job: jobReference,
                terms: .init(spaceID: space, id: selected.id),
                timing: .init(
                    startedAt: shift.details.startedAt, endedAt: shift.details.endedAt,
                    unpaidBreakSeconds: shift.details.unpaidBreakSeconds))
            return try WorkPayEntry(
                shift: record, financialDate: shift.details.day, overtimeSeconds: shift.details.overtimeSeconds,
                pieces: shift.details.pieces, fixedPeriods: shift.details.fixedPeriods)
        }
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: job.currency)
        let result = try LifeCalculationEngine.work(
            .init(context: context, job: jobRecord, terms: terms, entries: entries), currentReadBasis: read.basis)
        guard let totals = result.value else { throw DomainValidationError.invalidValue("work pay") }
        let policy = try DecimalQuantization(scale: job.currency.minorUnits)
        let (received, missing) = try receipts(job, ledger: read.ledger, through: cutoff)
        return try .init(
            gross: MoneyCalculations.quantize(totals.gross, using: policy).money,
            net: MoneyCalculations.quantize(totals.net, using: policy).money,
            paidHours: totals.paidHours, received: received, missingReceipts: missing,
            shiftCount: entries.filter { $0.financialDate <= cutoff }.count)
    }

    /// `price` divided by the net pay of an hour on the terms of `day`.
    public static func purchaseHours(for price: Money, job: NativeJob, on day: FinancialDate) throws -> PurchaseHours {
        guard let terms = job.terms(on: day) else { return .noTerms }
        let rate: Money
        let hoursPerUnit: ExactRational
        switch terms.definition.basis {
        case .hourly(let money):
            rate = money
            hoursPerUnit = .one
        case .fixed(let money), .piece(let money, _):
            guard let stated = terms.referenceHours else { return .noReferenceHours }
            rate = money
            hoursPerUnit = ExactRational(stated)
        }
        guard rate.currency == price.currency else { return .otherCurrency }
        let share = try ExactRational.one.subtracting(ExactRational(terms.definition.adjustments.userDeductionRate))
        let netPerHour = try ExactRational(rate.amount).multiplied(by: share).divided(by: hoursPerUnit)
        guard netPerHour.isPositive else { return .noNetPay }
        return .hours(
            try ExactRational(price.amount).divided(by: netPerHour),
            netPerHour: .init(value: netPerHour, unit: .money(rate.currency)), terms: terms)
    }

    /// Income components in the job currency that no other receipt of the job names, latest first.
    public static func receiptSources(
        for job: NativeJob, in book: LedgerBook, today: FinancialDate
    ) -> [NativeSourceRecords.Source] {
        let taken = Set(job.receipts.map(\.component))
        return NativeSourceRecords.sources(in: book, currency: job.currency, purpose: .income, today: today)
            .filter { !taken.contains($0.component.id) }
    }

    private static func coreTerms(
        _ job: NativeJob, metadata: RecordMetadata, reference: ScopedReference<Job>
    ) throws -> [PayTerms] {
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        return try job.terms.enumerated().map { index, terms in
            let end = index + 1 < job.terms.count ? try job.terms[index + 1].starts.adding(days: -1) : last
            return try PayTerms(
                id: terms.id, metadata: metadata, job: reference, effective: .init(start: terms.starts, end: end),
                definition: terms.definition)
        }
    }

    private static func receipts(
        _ job: NativeJob, ledger: LedgerBook, through cutoff: FinancialDate
    ) throws -> (Money, Int) {
        let effective = ledger.events.filter { $0.metadata.state.hasFinancialEffect }
        let events = Dictionary(uniqueKeysWithValues: effective.map { ($0.id, $0) })
        var total = Money(.zero, currency: job.currency)
        var missing = 0
        for link in job.receipts {
            guard let event = events[link.event],
                let component = event.components.first(where: { $0.id == link.component }),
                component.purpose == .income, component.amount.currency == job.currency
            else {
                missing += 1
                continue
            }
            if event.dates.financialDate <= cutoff { total = try total.adding(component.amount) }
        }
        return (total, missing)
    }
}

extension NativeLifeBook {
    private func jobIndex(_ id: EntityID<Job>) throws -> Int {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            throw DomainValidationError.missingReference("job")
        }
        return index
    }

    public mutating func recordShift(_ details: NativeShiftDetails, jobID: EntityID<Job>) throws {
        jobs[try jobIndex(jobID)].shifts.append(.init(details: details))
    }

    /// Replaces the values of a shift and retains the values it replaced. Receipts do not change.
    public mutating func correctShift(
        _ shiftID: EntityID<Shift>, details: NativeShiftDetails, jobID: EntityID<Job>, at instant: Date
    ) throws {
        let job = try jobIndex(jobID)
        guard let index = jobs[job].shifts.firstIndex(where: { $0.id == shiftID }) else {
            throw DomainValidationError.missingReference("shift")
        }
        let previous = jobs[job].shifts[index].details
        guard previous != details else { return }
        jobs[job].shifts[index].corrections.append(.init(previous: previous, correctedAt: instant))
        jobs[job].shifts[index].details = details
    }

    /// Removes a shift from the estimate, or returns it when `at` is nil.
    public mutating func setShiftRemoved(_ shiftID: EntityID<Shift>, jobID: EntityID<Job>, at instant: Date?) throws {
        let job = try jobIndex(jobID)
        guard let index = jobs[job].shifts.firstIndex(where: { $0.id == shiftID }) else {
            throw DomainValidationError.missingReference("shift")
        }
        jobs[job].shifts[index].removedAt = instant
    }

    /// Adds terms or replaces the terms with the same identity, and keeps the terms ordered by start day.
    public mutating func saveTerms(_ terms: NativeJobTerms, jobID: EntityID<Job>) throws {
        let job = try jobIndex(jobID)
        jobs[job].terms.removeAll { $0.id == terms.id }
        jobs[job].terms.append(terms)
        jobs[job].terms.sort { $0.starts < $1.starts }
    }

    public mutating func linkReceipt(_ link: NativeLifeRecordLink, jobID: EntityID<Job>) throws {
        jobs[try jobIndex(jobID)].receipts.append(link)
    }

    public mutating func unlinkReceipt(_ component: EntityID<EventComponent>, jobID: EntityID<Job>) throws {
        jobs[try jobIndex(jobID)].receipts.removeAll { $0.component == component }
    }
}

extension NativeLifeRules {
    static func validate(_ job: NativeJob) throws {
        try name(job.name)
        try unique(job.terms.map(\.id))
        try unique(job.terms.map(\.starts))
        try unique(job.shifts.map(\.id))
        try unique(job.receipts.map(\.component))
        guard job.terms.map(\.starts) == job.terms.map(\.starts).sorted() else {
            throw DomainValidationError.invalidState("job terms order")
        }
        for terms in job.terms {
            let money: Money
            switch terms.definition.basis {
            case .hourly(let rate), .fixed(let rate), .piece(let rate, _): money = rate
            }
            try money.require(currency: job.currency)
            try money.requireEntryPrecision()
            guard terms.referenceHours?.isPositive ?? true else {
                throw DomainValidationError.invalidValue("reference hours")
            }
        }
        for shift in job.shifts where shift.removedAt == nil {
            guard NativeWorkRecords.problem(shift.details, in: job, replacing: shift.id) == nil else {
                throw DomainValidationError.invalidValue("job shift")
            }
        }
    }
}
