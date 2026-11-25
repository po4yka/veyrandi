public import VeyrandiCore

public enum NativeWorkComparison {
    public enum Earnings: Hashable, Sendable {
        case value(netPay: Money, paidHours: ExactDecimal, shifts: Int)
        case noShifts
    }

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

    public static func defaultCost(_ plans: [NativePlan]) -> NativePlan? {
        plans.first { !$0.archived && $0.kind == .purchase && $0.estimate.map { $0.isPositive } == true }
    }
}
