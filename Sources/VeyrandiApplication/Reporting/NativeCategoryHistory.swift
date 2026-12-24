public import VeyrandiCore

public enum NativeCategoryBaselineKind: Hashable, Sendable {
    case previous(FinancialDateRange)
    case usual(periods: Int)
}

public enum NativeCategoryPartKind: Hashable, Sendable {
    case named(String)
    case other
    case repeating
    case single
}

public struct NativeCategoryHistory: Hashable, Sendable {
    public struct Step: Hashable, Sendable {
        public let period: FinancialDateRange
        public let amount: ExactQuantity?
        public let isEstimated: Bool
        public let events: [EntityID<LedgerEvent>]
        public let life: NativeLifeTimeReportParts
    }

    public struct Earlier: Hashable, Sendable {
        public let period: FinancialDateRange
        public let compared: FinancialDateRange
        public let amount: ExactQuantity
        public let isEstimated: Bool
        public let life: NativeLifeTimeReportParts
        let levels: [ExactQuantity]
    }

    public struct Baseline: Hashable, Sendable {
        public let kind: NativeCategoryBaselineKind
        public let levels: [ExactQuantity]
        public let amount: ExactQuantity
        public let change: ExactQuantity
        public let isEstimated: Bool
    }

    public struct Part: Hashable, Sendable {
        public let kind: NativeCategoryPartKind
        public let amount: ExactQuantity
        public let isEstimated: Bool
        public let events: [EntityID<LedgerEvent>]
        public let life: NativeLifeTimeReportParts
    }

    public struct Envelope: Hashable, Sendable {
        public let budgetID: EntityID<Budget>
        public let name: String
        public let figures: NativeBudgetEnvelopeFigures
        public let lastDay: FinancialDate
    }

    public let period: FinancialDateRange
    public let covered: FinancialDateRange
    public let levels: [ExactQuantity]
    public let life: NativeLifeTimeReportParts
    public let steps: [Step]
    public let earlier: [Earlier]
    public let baseline: Baseline?
    public let parts: [Part]
    public let envelope: Envelope?
    public let missingRateRows: [FinancialReportRow]
    public let holdsImported: Bool

    public func baselineHours(in time: NativeLifeTime) -> ExactRational? {
        guard let baseline else { return nil }
        let used = if case .usual = baseline.kind { earlier } else { Array(earlier.prefix(1)) }
        let hours = used.compactMap { time.expense($0.life)?.expense }
        guard hours.count == used.count else { return nil }
        do { return try NativeCategoryProjection.median(hours) } catch {
            NativeFailureLog.record("category baseline time", error)
            return nil
        }
    }
}
