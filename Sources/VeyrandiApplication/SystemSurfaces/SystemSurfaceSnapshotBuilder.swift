public import Foundation
public import VeyrandiCore

public enum SystemSurfaceSnapshotBuilder {
    public struct Input: Sendable {
        public let read: FinancialEngineRead
        public let spaceName: String
        public let currency: NativeCurrencyPreferences
        public let overview: NativeOverviewState?
        public let today: FinancialDate
        public let firstWeekday: Int
        public let timeZone: TimeZone
        public let now: Date
        public let localeIdentifier: String
        public let amountsHidden: Bool
        public let appLocked: Bool
        public let palette: NativePalette
        public let otherSpaces: [OtherSpace]

        public init(
            read: FinancialEngineRead, spaceName: String, currency: NativeCurrencyPreferences,
            overview: NativeOverviewState?, today: FinancialDate, firstWeekday: Int, timeZone: TimeZone, now: Date,
            localeIdentifier: String, amountsHidden: Bool, appLocked: Bool,
            palette: NativePalette = .slate,
            otherSpaces: [OtherSpace] = []
        ) {
            self.read = read; self.spaceName = spaceName; self.currency = currency; self.overview = overview
            self.today = today; self.firstWeekday = firstWeekday; self.timeZone = timeZone; self.now = now
            self.localeIdentifier = localeIdentifier; self.amountsHidden = amountsHidden; self.appLocked = appLocked
            self.palette = palette; self.otherSpaces = otherSpaces
        }
    }

    public struct OtherSpace: Sendable {
        public let read: FinancialEngineRead
        public let spaceName: String
        public let overview: NativeOverviewState?

        public init(read: FinancialEngineRead, spaceName: String, overview: NativeOverviewState?) {
            self.read = read; self.spaceName = spaceName; self.overview = overview
        }
    }

    public static func content(_ input: Input) throws -> SystemSurfaceContent? {
        guard let reporting = input.currency.reportingCurrency else { return nil }
        let period = try month(containing: input.today)
        let query = try NativeOverviewQuery(
            period: period, today: input.today, firstWeekday: overviewWeekday(input.firstWeekday),
            reportingCurrency: reporting, rates: input.currency.activeRates, valuationInstant: input.now,
            timeZone: input.timeZone)
        let overview = try NativeOverviewProjection.calculate(read: input.read, query: query)
        try Task.checkCancellation()
        let parts = SystemSurfaceContentParts(read: input.read, query: query, overview: overview)
        let previous = try month(containing: period.start.adding(days: -1))
        let previousQuery = try NativeOverviewQuery(
            period: previous, today: input.today, firstWeekday: query.firstWeekday, reportingCurrency: reporting,
            rates: query.rates, valuationInstant: input.now, timeZone: input.timeZone)
        let previousParts = SystemSurfaceContentParts(
            read: input.read, query: previousQuery,
            overview: try NativeOverviewProjection.calculate(read: input.read, query: previousQuery))
        try Task.checkCancellation()
        let content = try SystemSurfaceContent(
            spaceID: input.read.basis.spaceID.rawValue, spaceName: input.spaceName,
            reportingCurrency: reporting.code,
            cashFlow: parts.cashFlow(firstWeekday: input.firstWeekday),
            previousCashFlow: previousParts.cashFlow(firstWeekday: input.firstWeekday), budgets: parts.budgets(),
            accounts: parts.accounts(), upcoming: parts.upcoming(), netWorth: parts.netWorth(),
            trips: parts.trips(input.overview?.trips ?? []), subscriptions: parts.subscriptions())
        return input.amountsHidden ? content.hidingAmounts() : content
    }

    public static func snapshot(_ input: Input) -> SystemSurfaceSnapshot {
        let state: SystemSurfaceSnapshot.State
        if input.appLocked {
            state = .locked
        } else {
            do {
                state = try content(input).map { .ready($0) } ?? .unavailable(.noReportingCurrency)
            } catch {
                state = .unavailable(.calculationFailed)
            }
        }
        var others: [SystemSurfaceContent] = []
        if case .ready = state {
            for space in input.otherSpaces {
                do {
                    if let other = try content(input.replacing(space)) { others.append(other) }
                } catch {
                    NativeFailureLog.record("system surface other space", error)
                }
            }
        }
        return .init(
            generatedAt: input.now, day: input.today, timeZoneID: input.timeZone.identifier,
            localeIdentifier: input.localeIdentifier, amountsHidden: input.amountsHidden,
            palette: input.palette, state: state, otherSpaces: others)
    }

    public static func unavailable(  // swiftlint:disable:this function_parameter_count
        _ reason: SystemSurfaceUnavailableReason, appLocked: Bool, day: FinancialDate, timeZone: TimeZone,
        now: Date, localeIdentifier: String, amountsHidden: Bool,
        palette: NativePalette = .slate
    ) -> SystemSurfaceSnapshot {
        .init(
            generatedAt: now, day: day, timeZoneID: timeZone.identifier, localeIdentifier: localeIdentifier,
            amountsHidden: amountsHidden, palette: palette,
            state: appLocked ? .locked : .unavailable(reason))
    }

    static func month(containing day: FinancialDate) throws -> FinancialDateRange {
        let start = try FinancialDate(year: day.year, month: day.month, day: 1)
        let next =
            day.month == 12
            ? try FinancialDate(year: day.year + 1, month: 1, day: 1)
            : try FinancialDate(year: day.year, month: day.month + 1, day: 1)
        return try FinancialDateRange(start: start, end: next.adding(days: -1))
    }

    static func overviewWeekday(_ calendarWeekday: Int) -> Int {
        (calendarWeekday + 5) % 7 + 1
    }
}

extension SystemSurfaceSnapshotBuilder.Input {
    fileprivate func replacing(_ other: SystemSurfaceSnapshotBuilder.OtherSpace) -> Self {
        .init(
            read: other.read, spaceName: other.spaceName, currency: currency, overview: other.overview, today: today,
            firstWeekday: firstWeekday, timeZone: timeZone, now: now, localeIdentifier: localeIdentifier,
            amountsHidden: amountsHidden, appLocked: appLocked, palette: palette)
    }
}
