public struct FinancialDate: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) throws {
        guard (1...9999).contains(year), (1...12).contains(month), (1...31).contains(day) else {
            throw DomainValidationError.outOfRange("financial date")
        }
        guard day <= GregorianDay.monthLength(year: year, month: month) else {
            throw DomainValidationError.invalidValue("financial month day")
        }
        self.year = year
        self.month = month
        self.day = day
    }

    public func adding(days: Int) throws -> Self {
        let (index, overflow) = GregorianDay.index(self).addingReportingOverflow(days)
        guard !overflow else { throw DomainValidationError.outOfRange("financial day addition") }
        return try GregorianDay.date(at: index)
    }

    public func days(to other: Self) -> Int { GregorianDay.index(other) - GregorianDay.index(self) }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }

}

public struct FinancialDateRange: Hashable, Sendable {
    public let start: FinancialDate
    public let end: FinancialDate

    public init(start: FinancialDate, end: FinancialDate) throws {
        guard start <= end else { throw DomainValidationError.invalidValue("financial date range") }
        self.start = start
        self.end = end
    }

    public func contains(_ day: FinancialDate) -> Bool { start <= day && day <= end }
}
