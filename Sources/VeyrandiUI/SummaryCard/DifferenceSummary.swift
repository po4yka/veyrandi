public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct DifferencePeriod: Hashable, Sendable {
    public enum Timing: Hashable, Sendable { case past, inProgress, future }

    public let start: Date
    public let end: Date
    public let calendar: Calendar
    public let timing: Timing

    public init(start: Date, end: Date, calendar: Calendar, timing: Timing) {
        precondition(start <= end, "A period ends on or after its start.")
        self.start = start
        self.end = end
        self.calendar = calendar
        self.timing = timing
    }
}

public struct DifferenceTotals: Hashable, Sendable {
    public struct Side: Hashable, Sendable {
        public let amount: Money
        public let isEstimated: Bool

        public init(amount: Money, isEstimated: Bool = false) {
            self.amount = amount
            self.isEstimated = isEstimated
        }
    }

    public struct Share: Hashable, Sendable {
        public let chip: SummaryChip
        public let amount: Money
        public let isEstimated: Bool

        public init(chip: SummaryChip, amount: Money, isEstimated: Bool = false) {
            self.chip = chip
            self.amount = amount
            self.isEstimated = isEstimated
        }
    }

    public enum IncompleteSide: Hashable, Sendable { case income, expense, both }

    public struct MissingRates: Hashable, Sendable {
        public let side: IncompleteSide
        public let recordCount: Int
        public let currencyCodes: [String]

        public init(side: IncompleteSide, recordCount: Int, currencyCodes: [String]) {
            self.side = side
            self.recordCount = recordCount
            self.currencyCodes = currencyCodes
        }
    }

    public struct LifeShare: Hashable, Sendable {
        public let chip: SummaryChip
        public let value: NativeLifeTimeValue
        public let isEstimated: Bool

        public init(chip: SummaryChip, value: NativeLifeTimeValue, isEstimated: Bool = false) {
            self.chip = chip
            self.value = value
            self.isEstimated = isEstimated
        }
    }

    public struct Life: Hashable, Sendable {
        public let income: NativeLifeTimeValue?
        public let expense: NativeLifeTimeValue?
        public let difference: NativeLifeTimeValue?
        public let largest: [LifeShare]
        let categoryHours: [EntityID<VeyrandiCore.Category>?: ExactRational]

        public init(
            income: NativeLifeTimeValue?, expense: NativeLifeTimeValue?, difference: NativeLifeTimeValue?,
            largest: [LifeShare] = [], categoryHours: [EntityID<VeyrandiCore.Category>?: ExactRational] = [:]
        ) {
            self.income = income
            self.expense = expense
            self.difference = difference
            self.largest = largest
            self.categoryHours = categoryHours
        }
    }

    public let difference: Money
    public let income: Side?
    public let expense: Side?
    public let largest: [Share]
    public let missingRates: MissingRates?
    public let life: Life?

    public init(
        difference: Money, income: Side?, expense: Side?, largest: [Share] = [], missingRates: MissingRates? = nil,
        life: Life? = nil
    ) {
        self.life = life
        self.difference = difference
        self.income = income
        self.expense = expense
        self.largest = largest
        self.missingRates = missingRates
    }
}

public struct DifferenceSummary: Hashable, Sendable {
    public enum Phase: Hashable, Sendable {
        case loading
        case failed
        case loaded(DifferenceTotals)
    }

    public let period: DifferencePeriod
    public let currency: Currency
    public let isHidden: Bool
    public let phase: Phase

    public init(period: DifferencePeriod, currency: Currency, isHidden: Bool = false, phase: Phase) {
        self.period = period
        self.currency = currency
        self.isHidden = isHidden
        self.phase = phase
    }
}
