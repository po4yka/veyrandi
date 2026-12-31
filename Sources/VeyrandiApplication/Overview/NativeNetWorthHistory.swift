public import VeyrandiCore

public struct NativeNetWorthHistory: Hashable, Sendable {
    public struct Row: Hashable, Sendable, Identifiable {
        public let date: FinancialDate
        public let assets: Money?
        public let liabilities: Money?
        public let netWorth: Money?
        let exactNetWorth: ExactQuantity?
        public let change: Money?
        public let estimates: CapitalSnapshot.Estimates
        public let changeEstimated: Bool
        public let isCurrent: Bool
        public var isSaved = false
        public var id: FinancialDate { date }

        public init(
            date: FinancialDate, assets: Money?, liabilities: Money?, netWorth: Money?, exactNetWorth: ExactQuantity?,
            change: Money?,
            estimates: CapitalSnapshot.Estimates, changeEstimated: Bool, isCurrent: Bool
        ) {
            self.date = date
            self.assets = assets
            self.liabilities = liabilities
            self.netWorth = netWorth
            self.exactNetWorth = exactNetWorth
            self.change = change
            self.estimates = estimates
            self.changeEstimated = change != nil && changeEstimated
            self.isCurrent = isCurrent
        }

        public var isComplete: Bool { netWorth != nil }
        public var plotted: Double? { netWorth?.amount.doubleApproximation }
    }

    public struct Summary: Hashable, Sendable {
        public let first: FinancialDate
        public let last: FinancialDate
        public let change: Money?
        public let isEstimated: Bool
    }

    public enum Range: Hashable, Sendable {
        case recent
        case all
    }

    public enum Form: Hashable, Sendable {
        case line
        case comparison
    }

    public let rows: [Row]

    public init(points: [NativeOverviewCapitalPoint], today: FinancialDate) {
        let ordered = points.filter { $0.date <= today }.sorted { $0.date < $1.date }
        self.init(
            rows: ordered.indices.map { index in
                let point = ordered[index]
                let previousIsComplete = index > 0 && ordered[index - 1].netWorth != nil
                var row = Row(
                    date: point.date, assets: point.assets, liabilities: point.liabilities, netWorth: point.netWorth,
                    exactNetWorth: point.exactNetWorth,
                    change: point.netWorth != nil && previousIsComplete ? point.change : nil,
                    estimates: point.estimates, changeEstimated: point.changeEstimated, isCurrent: point.date == today)
                row.isSaved = point.isSaved
                return row
            })
    }

    public init(rows: [Row]) {
        self.rows = rows.sorted { $0.date < $1.date }
    }

    private var completeRows: [Row] { rows.filter(\.isComplete) }

    public var form: Form { completeRows.count >= 3 ? .line : .comparison }

    public var comparison: [Row] { form == .comparison ? completeRows : [] }

    public func hasGap(in range: Range) -> Bool {
        Self.containsGap(chartRows(in: range))
    }

    private static func containsGap(_ rows: [Row]) -> Bool {
        let complete = rows.filter(\.isComplete)
        guard let first = complete.first?.date, let last = complete.last?.date else { return false }
        return rows.contains { !$0.isComplete && $0.date > first && $0.date < last }
    }

    public var offersRecentRange: Bool {
        guard form == .line else { return false }
        let recent = recentRows.filter(\.isComplete).count
        return recent >= 3 && completeRows.count > recent
    }

    public func pageDate(for date: FinancialDate?) -> FinancialDate? {
        guard let date, let row = rows.first(where: { $0.date == date }) else { return nil }
        return row.isComplete && !row.isSaved && !row.isCurrent ? row.date : nil
    }

    public func pageDate(after selection: FinancialDate?, held: Bool, shown: FinancialDate?) -> FinancialDate? {
        held || selection == shown ? pageDate(for: selection) : nil
    }

    public func firstShown(in range: Range) -> Int {
        rows.count - chartRows(in: range).count
    }

    public func chartRows(in range: Range) -> [Row] {
        guard form == .line else { return [] }
        return range == .recent && offersRecentRange ? recentRows : rows
    }

    public func summary(in range: Range) -> Summary? {
        let shown = chartRows(in: range)
        let complete = shown.filter(\.isComplete)
        guard let first = complete.first, let last = complete.last else { return nil }
        var change: Money?
        var estimated = false
        if !Self.containsGap(shown), let end = last.exactNetWorth, let start = first.exactNetWorth {
            do {
                let difference = try end.subtracting(start)
                change = try NativeOverviewCapitalRead.money(difference)
                estimated = try NativeOverviewCapitalRead.estimated(
                    difference, converted: first.estimates.netWorth || last.estimates.netWorth)
            } catch {
                NativeFailureLog.record("net worth history change", error)
            }
        }
        return Summary(
            first: first.date, last: last.date, change: change,
            isEstimated: estimated)
    }

    private var recentRows: [Row] {
        guard let start = rows.filter({ !$0.isCurrent }).suffix(3).first?.date else { return rows }
        return rows.filter { $0.date >= start }
    }
}

public struct NativeCapitalBalanceShares: Hashable, Sendable {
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

    public var netWorthWeight: Double { netWorth.map(Self.weight) ?? 0 }
    public var liabilitiesWeight: Double { Self.weight(liabilities) }

    private static func weight(_ share: ExactRational) -> Double {
        do {
            let rounded = try share.quantized(using: DecimalQuantization(scale: 6))
            return rounded.value.doubleApproximation
        } catch {
            NativeFailureLog.record("capital balance share weight", error)
            return 0
        }
    }
}
