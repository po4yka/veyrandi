import Foundation

public struct WorkPayEntry: Hashable, Sendable {
    public let shift: Shift
    public let financialDate: FinancialDate
    public let overtimeSeconds: ExactDecimal
    public let pieces: ExactDecimal
    public let fixedPeriods: ExactDecimal

    public init(
        shift: Shift, financialDate: FinancialDate, overtimeSeconds: ExactDecimal = .zero,
        pieces: ExactDecimal = .zero, fixedPeriods: ExactDecimal = .zero
    ) throws {
        guard !overtimeSeconds.isNegative, !pieces.isNegative, !fixedPeriods.isNegative else {
            throw DomainValidationError.outOfRange("work quantities")
        }
        self.shift = shift
        self.financialDate = financialDate
        self.overtimeSeconds = overtimeSeconds
        self.pieces = pieces
        self.fixedPeriods = fixedPeriods
    }
}

public struct WorkPayRead: Hashable, Sendable {
    public let context: FinancialCalculationContext
    public let job: Job
    public let terms: [PayTerms]
    public let entries: [WorkPayEntry]

    public init(context: FinancialCalculationContext, job: Job, terms: [PayTerms], entries: [WorkPayEntry]) {
        self.context = context
        self.job = job
        self.terms = terms
        self.entries = entries
    }
}

public struct WorkPayTotals: Hashable, Sendable {
    public let read: WorkPayRead
    public let gross: ExactQuantity
    public let net: ExactQuantity
    public let paidHours: ExactRational
}

public enum LifeCalculationEngine {
    public static func work(
        _ read: WorkPayRead, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<WorkPayTotals> {
        try read.context.requireCurrent(currentReadBasis)
        try read.job.metadata.require(spaceID: read.context.basis.spaceID)
        try PlanningValidation.unique(read.terms.map(\.id))
        try PlanningValidation.unique(read.entries.map { $0.shift.id })
        guard read.entries.count <= 10000 else { throw DomainValidationError.outOfRange("work entries") }
        for term in read.terms {
            try term.metadata.require(spaceID: read.context.basis.spaceID)
            guard term.job.id == read.job.id else { throw DomainValidationError.missingReference("pay job") }
        }
        for entry in read.entries { try entry.shift.metadata.require(spaceID: read.context.basis.spaceID) }
        try requireNonOverlappingShifts(read)
        let captured = try WorkPayCapture.context(read)
        var state = WorkPayState(currency: read.context.reportingCurrency)
        for entry in read.entries where entry.shift.metadata.state.hasFinancialEffect {
            try entry.shift.metadata.require(spaceID: read.context.basis.spaceID)
            guard entry.shift.job.id == read.job.id,
                let term = read.terms.first(where: { $0.id == entry.shift.terms.id }),
                term.metadata.state.hasFinancialEffect, term.effective.contains(entry.financialDate)
            else { throw DomainValidationError.missingReference("effective pay terms") }
            guard entry.financialDate <= read.context.cutoff else { continue }
            try state.include(entry, term: term, context: read.context)
        }
        return try FinancialCalculationResult(
            context: captured, formula: "work-pay",
            value: WorkPayTotals(read: read, gross: state.gross, net: state.net, paidHours: state.hours),
            gaps: state.gaps)
    }

    /// Effective shifts of the job use half-open intervals, so a shift may start when another ends.
    private static func requireNonOverlappingShifts(_ read: WorkPayRead) throws {
        let timings = read.entries.map(\.shift)
            .filter { $0.metadata.state.hasFinancialEffect && $0.job.id == read.job.id }
            .map(\.timing)
            .filter { $0.endedAt > $0.startedAt }
            .sorted { $0.startedAt < $1.startedAt }
        var latestEnd: Date?
        for timing in timings {
            if let latestEnd, timing.startedAt < latestEnd {
                throw DomainValidationError.invalidValue("overlapping work shifts")
            }
            latestEnd = max(latestEnd ?? timing.endedAt, timing.endedAt)
        }
    }
}
