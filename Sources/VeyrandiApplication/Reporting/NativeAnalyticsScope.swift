public import VeyrandiCore

/// The Week, Month, and Year control of Analytics.
public enum NativeAnalyticsRange: String, CaseIterable, Hashable, Sendable {
    case week, month, year
}

public enum NativeAnalyticsStatus: Hashable, Sendable {
    case inProgress, ended, upcoming
}

/// One named period of Analytics. `firstWeekday` is 1 for Monday through 7 for Sunday, as in `NativeOverviewQuery`.
public struct NativeAnalyticsScope: Hashable, Sendable {
    public let range: NativeAnalyticsRange
    public let period: FinancialDateRange
    public let firstWeekday: Int

    public init(range: NativeAnalyticsRange, containing day: FinancialDate, firstWeekday: Int) throws {
        guard (1...7).contains(firstWeekday) else { throw DomainValidationError.invalidValue("analytics week") }
        self.range = range
        self.firstWeekday = firstWeekday
        switch range {
        case .week:
            let start = try Self.weekStart(of: day, firstWeekday: firstWeekday)
            period = try .init(start: start, end: start.adding(days: 6))
        case .month:
            period = try Self.month(year: day.year, month: day.month)
        case .year:
            period = try .init(
                start: .init(year: day.year, month: 1, day: 1), end: .init(year: day.year, month: 12, day: 31))
        }
    }

    public func stepped(by delta: Int) throws -> Self {
        switch range {
        case .week:
            return try .init(range: range, containing: period.start.adding(days: 7 * delta), firstWeekday: firstWeekday)
        case .month:
            let index = period.start.year * 12 + period.start.month - 1 + delta
            let (year, month) = index.quotientAndRemainder(dividingBy: 12)
            return try .init(
                range: range, containing: .init(year: year, month: month + 1, day: 1), firstWeekday: firstWeekday)
        case .year:
            return try .init(
                range: range, containing: .init(year: period.start.year + delta, month: 1, day: 1),
                firstWeekday: firstWeekday)
        }
    }

    public func status(today: FinancialDate) -> NativeAnalyticsStatus {
        if today < period.start { return .upcoming }
        return today > period.end ? .ended : .inProgress
    }

    /// The days that have happened. A period that has not started keeps its whole range for future-dated records.
    public func covered(today: FinancialDate) throws -> FinancialDateRange {
        status(today: today) == .inProgress ? try .init(start: period.start, end: today) : period
    }

    /// The days that the Over time and Flow component draws. A year draws its current or last month to date.
    public func chartPeriod(today: FinancialDate) throws -> FinancialDateRange {
        guard range == .year else { return period }
        let last = status(today: today) == .inProgress ? today : period.end
        return try Self.month(year: last.year, month: last.month)
    }

    static func weekStart(of day: FinancialDate, firstWeekday: Int) throws -> FinancialDate {
        let monday = try FinancialDate(year: 1970, month: 1, day: 5)
        let weekday = (monday.days(to: day) % 7 + 7) % 7 + 1
        return try day.adding(days: -((weekday - firstWeekday + 7) % 7))
    }

    private static func month(year: Int, month: Int) throws -> FinancialDateRange {
        let start = try FinancialDate(year: year, month: month, day: 1)
        let next =
            month == 12
            ? try FinancialDate(year: year + 1, month: 1, day: 1)
            : try FinancialDate(year: year, month: month + 1, day: 1)
        return try .init(start: start, end: next.adding(days: -1))
    }
}

/// The data bounds of every Analytics period stepper. Previous stops at the period of the earliest record, and Next
/// stops at the current period or the period of the latest future-dated record.
public struct NativeAnalyticsBounds: Hashable, Sendable {
    public let earliest: FinancialDate?
    public let latest: FinancialDate

    public init(earliest: FinancialDate?, latest: FinancialDate) {
        self.earliest = earliest
        self.latest = latest
    }

    public init(read: FinancialEngineRead, today: FinancialDate) throws {
        let book = read.ledger
        // A record in Trash is in no report, so it opens no period.
        let days =
            book.events.filter { $0.metadata.state.hasFinancialEffect }.map(\.dates.financialDate)
            + book.openings.filter { $0.metadata.state.hasFinancialEffect }.map(\.date)
        self.init(earliest: days.min(), latest: max(days.max() ?? today, today))
    }

    public func canStepBack(from scope: NativeAnalyticsScope) -> Bool {
        earliest.map { $0 < scope.period.start } ?? false
    }

    public func canStepForward(from scope: NativeAnalyticsScope) -> Bool {
        latest > scope.period.end
    }

    /// Every period inside the bounds, newest first, for the period menu.
    public func scopes(range: NativeAnalyticsRange, firstWeekday: Int) throws -> [NativeAnalyticsScope] {
        var scope = try NativeAnalyticsScope(range: range, containing: latest, firstWeekday: firstWeekday)
        var scopes = [scope]
        while canStepBack(from: scope) {
            scope = try scope.stepped(by: -1)
            scopes.append(scope)
        }
        return scopes
    }
}
