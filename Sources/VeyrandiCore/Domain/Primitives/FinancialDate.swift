public struct FinancialDate: Hashable, Comparable, Sendable, Codable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) throws {
        self = try Self.validated(year: year, month: month, day: day).get()
    }

    public init?(checkedYear year: Int, month: Int, day: Int) {
        guard case .success(let date) = Self.validated(year: year, month: month, day: day) else { return nil }
        self = date
    }

    private init(validYear year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    private static func validated(year: Int, month: Int, day: Int) -> Result<Self, DomainValidationError> {
        guard (1...9999).contains(year), (1...12).contains(month), (1...31).contains(day) else {
            return .failure(.outOfRange("financial date"))
        }
        guard day <= GregorianDay.monthLength(year: year, month: month) else {
            return .failure(.invalidValue("financial month day"))
        }
        return .success(Self(validYear: year, month: month, day: day))
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            year: container.decode(Int.self, forKey: .year), month: container.decode(Int.self, forKey: .month),
            day: container.decode(Int.self, forKey: .day))
    }

    public func adding(days: Int) throws -> Self {
        let (index, overflow) = GregorianDay.index(self).addingReportingOverflow(days)
        guard !overflow else { throw DomainValidationError.outOfRange("financial day addition") }
        return try GregorianDay.date(at: index)
    }

    public var daysInMonth: Int { GregorianDay.monthLength(year: year, month: month) }

    public func days(to other: Self) -> Int { GregorianDay.index(other) - GregorianDay.index(self) }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }

}

public struct FinancialDateRange: Hashable, Sendable, Codable {
    public let start: FinancialDate
    public let end: FinancialDate

    public init(start: FinancialDate, end: FinancialDate) throws {
        guard let range = Self(checkedStart: start, end: end) else {
            throw DomainValidationError.invalidValue("financial date range")
        }
        self = range
    }

    public init?(checkedStart start: FinancialDate, end: FinancialDate) {
        guard start <= end else { return nil }
        self.start = start
        self.end = end
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            start: container.decode(FinancialDate.self, forKey: .start),
            end: container.decode(FinancialDate.self, forKey: .end))
    }

    public func contains(_ day: FinancialDate) -> Bool { start <= day && day <= end }
}
