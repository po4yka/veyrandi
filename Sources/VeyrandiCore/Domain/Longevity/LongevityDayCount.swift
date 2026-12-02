public struct LongevityDayCount: Hashable, Sendable {
    public let days: Int
    public let calculated: FinancialDate

    public init(days: Int, calculated: FinancialDate) {
        self.days = days
        self.calculated = calculated
    }

    public init(medianYears: Int, calculated: FinancialDate) {
        self.init(days: (medianYears * 1461 + 2) / 4, calculated: calculated)
    }

    public func remaining(on date: FinancialDate) -> Int {
        max(0, days - max(0, calculated.days(to: date)))
    }
}
