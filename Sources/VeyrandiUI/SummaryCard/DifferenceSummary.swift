public import Foundation
public import VeyrandiCore

/// The period of a Difference card. The owner computes the timing from its clock; the card reads no clock.
public struct DifferencePeriod: Hashable, Sendable {
    public enum Timing: Hashable, Sendable { case past, inProgress, future }

    public let start: Date
    /// The last day of the period, inclusive.
    public let end: Date
    /// The calendar of the space. Its time zone places the dates.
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

/// Cash flow totals of one period, prepared by the owner. The card does no financial arithmetic.
public struct DifferenceTotals: Hashable, Sendable {
    public struct Side: Hashable, Sendable {
        public let amount: Money
        /// The side contains a record converted at an accepted older rate.
        public let isEstimated: Bool

        public init(amount: Money, isEstimated: Bool = false) {
            self.amount = amount
            self.isEstimated = isEstimated
        }
    }

    public struct Share: Hashable, Sendable {
        public let chip: SummaryChip
        public let amount: Money

        public init(chip: SummaryChip, amount: Money) {
            self.chip = chip
            self.amount = amount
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

    public let difference: Money
    /// Nil when the period has no income record.
    public let income: Side?
    /// Nil when the period has no expense record.
    public let expense: Side?
    /// The categories with the largest expense, in name order; more than one on a tie.
    public let largest: [Share]
    public let missingRates: MissingRates?

    public init(
        difference: Money, income: Side?, expense: Side?, largest: [Share] = [], missingRates: MissingRates? = nil
    ) {
        self.difference = difference
        self.income = income
        self.expense = expense
        self.largest = largest
        self.missingRates = missingRates
    }
}

/// Everything the Difference card shows, supplied by its owner.
public struct DifferenceSummary: Hashable, Sendable {
    public enum Phase: Hashable, Sendable {
        case loading
        case failed
        case loaded(DifferenceTotals)
    }

    public let period: DifferencePeriod
    /// The reporting currency.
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
