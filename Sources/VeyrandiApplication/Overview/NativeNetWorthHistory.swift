import Foundation
public import VeyrandiCore

/// The projection of the net worth history (DESIGN.md section 5, Planning and Capital screens): the month-end
/// snapshots of the Capital projection and today as ordered rows with exact values, the range rule, the figure
/// of a range, and the form of the section. The rows hold `Money` only; the view formats every shown and spoken
/// amount, and the plotted `Double` is geometry.
public struct NativeNetWorthHistory: Hashable, Sendable {
    /// One snapshot. A row without a net worth is an incomplete snapshot: it breaks the line and shows as
    /// unavailable in the list.
    public struct Row: Hashable, Sendable, Identifiable {
        public let date: FinancialDate
        public let netWorth: Money?
        /// The change since the previous snapshot of the list. It is unavailable for the first snapshot, which has
        /// no earlier snapshot to name, and when this snapshot or the previous one is incomplete, so no change is
        /// inferred across a gap.
        public let change: Money?
        public let isEstimated: Bool
        /// The snapshot of today, which is the current period of the trend line.
        public let isCurrent: Bool
        public var id: FinancialDate { date }

        public init(date: FinancialDate, netWorth: Money?, change: Money?, isEstimated: Bool, isCurrent: Bool) {
            self.date = date
            self.netWorth = netWorth
            self.change = change
            self.isEstimated = isEstimated
            self.isCurrent = isCurrent
        }

        public var isComplete: Bool { netWorth != nil }
        /// The plot coordinate. It is geometry only and never becomes a shown or spoken amount.
        public var plotted: Double? { netWorth.map { NSDecimalNumber(decimal: $0.amount.decimalValue).doubleValue } }
    }

    /// The first and the last complete snapshot of a range and the change between them.
    public struct Summary: Hashable, Sendable {
        public let first: FinancialDate
        public let last: FinancialDate
        /// The last value less the first value; unavailable when an incomplete snapshot lies between them.
        public let change: Money?
        public let isEstimated: Bool
    }

    public enum Range: Hashable, Sendable {
        /// The last three month ends and today.
        case recent
        case all
    }

    public enum Form: Hashable, Sendable {
        /// Three or more complete snapshots: a trend line.
        case line
        /// Fewer: the dated figures as a two-point comparison.
        case comparison
    }

    /// Every snapshot in date order, complete or not.
    public let rows: [Row]

    /// The snapshots of the Capital projection. The change of the first snapshot and a change that crosses an
    /// incomplete snapshot are dropped, because the snapshot they start from is not in the list.
    public init(points: [NativeOverviewCapitalPoint], today: FinancialDate) {
        let ordered = points.sorted { $0.date < $1.date }
        self.init(
            rows: ordered.indices.map { index in
                let point = ordered[index]
                let previousIsComplete = index > 0 && ordered[index - 1].netWorth != nil
                return Row(
                    date: point.date, netWorth: point.netWorth,
                    change: point.netWorth != nil && previousIsComplete ? point.change : nil,
                    isEstimated: point.isEstimated, isCurrent: point.date == today)
            })
    }

    /// Rows that are already built, for example the synthetic rows of a preview; they are put in date order.
    public init(rows: [Row]) {
        self.rows = rows.sorted { $0.date < $1.date }
    }

    private var completeRows: [Row] { rows.filter(\.isComplete) }

    public var form: Form { completeRows.count >= 3 ? .line : .comparison }

    /// The complete snapshots as dated figures, when there are fewer than three.
    public var comparison: [Row] { form == .comparison ? completeRows : [] }

    /// An incomplete snapshot lies between the first and the last complete snapshot that the range draws, so the
    /// line breaks there. A gap outside the range does not break the line that the range shows.
    public func hasGap(in range: Range) -> Bool {
        Self.containsGap(chartRows(in: range))
    }

    private static func containsGap(_ rows: [Row]) -> Bool {
        let complete = rows.filter(\.isComplete)
        guard let first = complete.first?.date, let last = complete.last?.date else { return false }
        return rows.contains { !$0.isComplete && $0.date > first && $0.date < last }
    }

    /// The range control offers the recent range only when at least three complete snapshots fall in it and the
    /// whole history has more; All is always the other choice.
    public var offersRecentRange: Bool {
        guard form == .line else { return false }
        let recent = recentRows.filter(\.isComplete).count
        return recent >= 3 && completeRows.count > recent
    }

    /// The rows the line draws for a range, incomplete ones included so the line breaks at them. A range that
    /// the control does not offer shows All. The comparison form has no line.
    public func chartRows(in range: Range) -> [Row] {
        guard form == .line else { return [] }
        return range == .recent && offersRecentRange ? recentRows : rows
    }

    /// The dates and the change at rest above the line; `nil` for the comparison form.
    public func summary(in range: Range) -> Summary? {
        let shown = chartRows(in: range)
        let complete = shown.filter(\.isComplete)
        guard let first = complete.first, let last = complete.last else { return nil }
        var change: Money?
        if !Self.containsGap(shown), let end = last.netWorth, let start = first.netWorth {
            change = try? end.subtracting(start)
        }
        return Summary(
            first: first.date, last: last.date, change: change, isEstimated: first.isEstimated || last.isEstimated)
    }

    /// The last three month ends and today. Today is the only row after the month ends.
    private var recentRows: [Row] {
        guard let start = rows.filter({ !$0.isCurrent }).suffix(3).first?.date else { return rows }
        return rows.filter { $0.date >= start }
    }
}

/// The shares of the capital balance bar (DESIGN.md section 5, track and strip language): the whole bar is the
/// assets of today, the net worth is the ink segment, and the liabilities are the outlined segment at the end.
/// A negative net worth leaves the liabilities only. Incomplete totals give no shares.
public struct NativeCapitalBalanceShares: Hashable, Sendable {
    /// The net worth share of the assets; `nil` when the net worth is negative.
    public let netWorth: ExactRational?
    public let liabilities: ExactRational

    public init?(assets: Money?, liabilities: Money?, netWorth: Money?) {
        guard let assets, let liabilities, let netWorth, assets.isPositive, !liabilities.isNegative,
            assets.currency == liabilities.currency, assets.currency == netWorth.currency,
            netWorth.amount <= assets.amount
        else { return nil }
        do {
            if netWorth.isNegative {
                self.netWorth = nil
                self.liabilities = .one
            } else {
                self.netWorth = try ExactRational(numerator: netWorth.amount, denominator: assets.amount)
                self.liabilities = try ExactRational(numerator: liabilities.amount, denominator: assets.amount)
            }
        } catch {
            return nil
        }
    }

    /// The weights that split the width of the bar. They are geometry only.
    public var netWorthWeight: Double { netWorth.map(Self.weight) ?? 0 }
    public var liabilitiesWeight: Double { Self.weight(liabilities) }

    private static func weight(_ share: ExactRational) -> Double {
        guard let policy = try? DecimalQuantization(scale: 6), let rounded = try? share.quantized(using: policy) else {
            return 0
        }
        return NSDecimalNumber(decimal: rounded.value.decimalValue).doubleValue
    }
}
