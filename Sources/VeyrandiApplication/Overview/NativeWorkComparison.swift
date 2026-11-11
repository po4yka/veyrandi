public import VeyrandiCore

/// The inputs of the work-time comparison from the viewing person's own jobs and pay (owner decision 2026-10-16).
/// They come from the shifts of one job in one period, so the paid hours and the net pay match.
public enum NativeWorkComparison {
    public enum Earnings: Hashable, Sendable {
        case value(netPay: Money, paidHours: ExactDecimal, shifts: Int)
        /// The job has no shift in the period. The fix is to add a shift or to choose another period.
        case noShifts
    }

    /// The estimated net pay and the paid hours of the active shifts of `job` in `period`.
    public static func earnings(
        job: NativeJob, period: FinancialDateRange, read: FinancialEngineRead
    ) throws -> Earnings {
        var scoped = job
        scoped.shifts = job.shifts.filter { $0.removedAt == nil && period.contains($0.details.day) }
        guard !scoped.shifts.isEmpty else { return .noShifts }
        let summary = try NativeWorkRecords.summary(scoped, read: read, cutoff: period.end)
        guard summary.net.isPositive, summary.paidHours.isPositive else { return .noShifts }
        let hours = try summary.paidHours.quantized(using: DecimalQuantization(scale: 6)).value
        return .value(netPay: summary.net, paidHours: hours, shifts: summary.shiftCount)
    }

    /// The default cost of a space: its first active purchase plan with a price, in the stored order. A space
    /// without one has no default, and the page asks for a cost.
    public static func defaultCost(_ plans: [NativePlan]) -> NativePlan? {
        plans.first { !$0.archived && $0.kind == .purchase && $0.estimate.map { $0.isPositive } == true }
    }
}
