import Foundation
public import VeyrandiCore

public struct NativeWorkMonth: Hashable, Sendable, Identifiable {
    public let year: Int
    public let month: Int
    public let estimate: Money?
    public let received: Money?

    public var id: Int { year * 100 + month }

    public var difference: Money? {
        guard let estimate, let received else { return nil }
        do { return try received.subtracting(estimate) } catch { return nil }
    }
}

extension NativeWorkRecords {
    public static func months(_ job: NativeJob, read: FinancialEngineRead, cutoff: FinancialDate) -> [NativeWorkMonth] {
        let receipts = receiptAmounts(job, ledger: read.ledger).filter { $0.day <= cutoff }
        let shiftDays = job.activeShifts.map(\.details.day).filter { $0 <= cutoff }
        let keys = Set(receipts.map { monthKey($0.day) } + shiftDays.map(monthKey))
        let zero = Money(.zero, currency: job.currency)
        return keys.sorted(by: >).map { month in
            let received = sum(receipts.filter { monthKey($0.day) == month }.map(\.amount), from: zero)
            var monthly = job
            monthly.receipts = []
            monthly.shifts = job.shifts.filter { monthKey($0.details.day) == month }
            let estimate = net(monthly, read: read, cutoff: cutoff)
            return NativeWorkMonth(year: month / 100, month: month % 100, estimate: estimate, received: received)
        }
    }

    private static func net(_ job: NativeJob, read: FinancialEngineRead, cutoff: FinancialDate) -> Money? {
        summaryIfAvailable(job, read: read, cutoff: cutoff)?.net
    }

    private static func sum(_ amounts: [Money], from zero: Money) -> Money? {
        do { return try amounts.reduce(zero) { try $0.adding($1) } } catch { return nil }
    }

    private static func monthKey(_ day: FinancialDate) -> Int { day.year * 100 + day.month }
}
