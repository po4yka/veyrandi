public import VeyrandiCore

public struct NativeLifeTimeReportParts: Hashable, Sendable {
    public let parts: [NativeLifeTimePart]
    public let incomeComplete: Bool
    public let expenseComplete: Bool

    public init(report: FinancialReport) {
        self.init(rows: report.rows, refunds: NativeLifeTimeRefunds(events: report.read.source.ledger.events))
    }

    init(parts: [NativeLifeTimePart], incomeComplete: Bool, expenseComplete: Bool) {
        self.parts = parts
        self.incomeComplete = incomeComplete
        self.expenseComplete = expenseComplete
    }

    init(rows: [FinancialReportRow], refunds: NativeLifeTimeRefunds) {
        var parts: [NativeLifeTimePart] = []
        var incomeComplete = true
        var expenseComplete = true
        for row in rows where row.income || row.expense || row.refund {
            if row.refund {
                do {
                    parts.append(contentsOf: try refunds.parts(for: row))
                } catch {
                    expenseComplete = false
                }
            } else if let part = NativeLifeTimePart(
                kind: row.income ? .income : .expense, original: row.original, share: row.share,
                date: row.date, category: row.category?.id)
            {
                parts.append(part)
            } else if row.income {
                incomeComplete = false
            } else {
                expenseComplete = false
            }
        }
        self.parts = parts
        self.incomeComplete = incomeComplete
        self.expenseComplete = expenseComplete
    }
}

extension NativeLifeTime {
    public func expense(_ report: NativeLifeTimeReportParts) -> NativeLifeTimeFlow? {
        guard report.expenseComplete else { return nil }
        let flow = flow(report.parts)
        return flow.expense == nil ? nil : flow
    }
}
