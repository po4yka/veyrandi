public import Foundation
public import VeyrandiCore

public struct SystemSurfaceLifeTimeSource: Hashable, Sendable {
    public struct Schedule: Hashable, Sendable, Codable {
        public let weekday: Int
        public let hour: Int
        public let minute: Int

        public init(weekday: Int, hour: Int, minute: Int) {
            self.weekday = weekday; self.hour = hour; self.minute = minute
        }
    }

    public let days: Int
    public let counted: FinancialDate
    public let time: NativeLifeTime?
    public let widget: Bool
    public let reminder: Schedule?

    public init(days: Int, counted: FinancialDate, time: NativeLifeTime?, widget: Bool, reminder: Schedule?) {
        self.days = days; self.counted = counted; self.time = time; self.widget = widget; self.reminder = reminder
    }

    public var isPublished: Bool { widget || reminder != nil }
}

public enum SystemSurfaceLifeTimeUnit: String, Hashable, Sendable, Codable {
    case minutes, hours, days
}

public struct SystemSurfaceLifeTime: Hashable, Sendable, Codable {
    public struct Total: Hashable, Sendable, Codable {
        public let unit: SystemSurfaceLifeTimeUnit
        public let number: Decimal
        public let period: FinancialDateRange
        public let asOf: FinancialDate

        public init(unit: SystemSurfaceLifeTimeUnit, number: Decimal, period: FinancialDateRange, asOf: FinancialDate) {
            self.unit = unit; self.number = number; self.period = period; self.asOf = asOf
        }
    }

    public let days: Int
    public let counted: FinancialDate
    public let total: Total?

    public init(days: Int, counted: FinancialDate, total: Total?) {
        self.days = days; self.counted = counted; self.total = total
    }

    public func remaining(on day: FinancialDate) -> Int {
        max(0, days - max(0, counted.days(to: day)))
    }

    public static func values(
        _ source: SystemSurfaceLifeTimeSource?, report: FinancialReport?, period: FinancialDateRange?,
        today: FinancialDate, withheld: Bool
    ) -> SystemSurfaceLifeTime? {
        guard let source, source.isPublished, !withheld else { return nil }
        var total: Total?
        let money = report?.totals.netSpending.value
        if let report, let period, let time = source.time,
            let value = NativeLifeTimeValue.shown(
                NativeLifeTime.follows(time.expense(NativeLifeTimeReportParts(report: report))?.expense, money)),
            !ExactRational(value.number).isZero || money?.isZero == true
        {
            let unit: SystemSurfaceLifeTimeUnit =
                switch value.unit {
                case .minutes: .minutes
                case .hours: .hours
                case .days: .days
                }
            total = .init(unit: unit, number: value.number.decimalValue, period: period, asOf: today)
        }
        return .init(days: source.days, counted: source.counted, total: total)
    }
}
