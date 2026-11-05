public import Foundation
public import VeyrandiCore

/// Builds the system surface snapshot in the host app from the accepted ledger read. It is pure and synchronous,
/// so the app runs it off the main actor and once for each change of its inputs.
public enum SystemSurfaceSnapshotBuilder {
    public struct Input: Sendable {
        public let read: FinancialEngineRead
        public let spaceName: String
        public let currency: NativeCurrencyPreferences
        public let overview: NativeOverviewState?
        public let today: FinancialDate
        /// The `Calendar` convention: 1 is Sunday and 7 is Saturday.
        public let firstWeekday: Int
        public let timeZone: TimeZone
        public let now: Date
        public let localeIdentifier: String
        public let amountsHidden: Bool
        public let appLocked: Bool
        public let lockScreenOutput: SystemSurfaceLockScreenOutput
        public let palette: NativePalette
        public let otherSpaces: [OtherSpace]

        public init(
            read: FinancialEngineRead, spaceName: String, currency: NativeCurrencyPreferences,
            overview: NativeOverviewState?, today: FinancialDate, firstWeekday: Int, timeZone: TimeZone, now: Date,
            localeIdentifier: String, amountsHidden: Bool, appLocked: Bool,
            lockScreenOutput: SystemSurfaceLockScreenOutput, palette: NativePalette = .slate,
            otherSpaces: [OtherSpace] = []
        ) {
            self.read = read; self.spaceName = spaceName; self.currency = currency; self.overview = overview
            self.today = today; self.firstWeekday = firstWeekday; self.timeZone = timeZone; self.now = now
            self.localeIdentifier = localeIdentifier; self.amountsHidden = amountsHidden; self.appLocked = appLocked
            self.lockScreenOutput = lockScreenOutput; self.palette = palette; self.otherSpaces = otherSpaces
        }
    }

    /// The accepted read of a space that is not open.
    public struct OtherSpace: Sendable {
        public let read: FinancialEngineRead
        public let spaceName: String
        public let overview: NativeOverviewState?

        public init(read: FinancialEngineRead, spaceName: String, overview: NativeOverviewState?) {
            self.read = read; self.spaceName = spaceName; self.overview = overview
        }
    }

    /// The content of the current calendar month, with the hidden projection applied. It ignores the app lock,
    /// which only `snapshot(_:)` and the surface projections apply. Nil when there is no reporting currency.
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

    /// The snapshot to write. It never throws: a failed calculation gives an unavailable state, not a value.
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
        if case .ready = state { others = input.otherSpaces.compactMap { try? content(input.replacing($0)) } }
        return .init(
            generatedAt: input.now, day: input.today, timeZoneID: input.timeZone.identifier,
            localeIdentifier: input.localeIdentifier, amountsHidden: input.amountsHidden,
            lockScreenOutput: input.lockScreenOutput, palette: input.palette, state: state, otherSpaces: others)
    }

    /// A snapshot without content, for example before a space is open. The app lock takes priority.
    public static func unavailable(  // swiftlint:disable:this function_parameter_count
        _ reason: SystemSurfaceUnavailableReason, appLocked: Bool, day: FinancialDate, timeZone: TimeZone,
        now: Date, localeIdentifier: String, amountsHidden: Bool, lockScreenOutput: SystemSurfaceLockScreenOutput,
        palette: NativePalette = .slate
    ) -> SystemSurfaceSnapshot {
        .init(
            generatedAt: now, day: day, timeZoneID: timeZone.identifier, localeIdentifier: localeIdentifier,
            amountsHidden: amountsHidden, lockScreenOutput: lockScreenOutput, palette: palette,
            state: appLocked ? .locked : .unavailable(reason))
    }

    /// The calendar month that contains `day`.
    static func month(containing day: FinancialDate) throws -> FinancialDateRange {
        let start = try FinancialDate(year: day.year, month: day.month, day: 1)
        let next =
            day.month == 12
            ? try FinancialDate(year: day.year + 1, month: 1, day: 1)
            : try FinancialDate(year: day.year, month: day.month + 1, day: 1)
        return try FinancialDateRange(start: start, end: next.adding(days: -1))
    }

    /// The Overview query counts weekdays from Monday as 1; the input uses the `Calendar` convention.
    static func overviewWeekday(_ calendarWeekday: Int) -> Int {
        (calendarWeekday + 5) % 7 + 1
    }
}

extension SystemSurfaceSnapshotBuilder.Input {
    /// The same choices for another space.
    fileprivate func replacing(_ other: SystemSurfaceSnapshotBuilder.OtherSpace) -> Self {
        .init(
            read: other.read, spaceName: other.spaceName, currency: currency, overview: other.overview, today: today,
            firstWeekday: firstWeekday, timeZone: timeZone, now: now, localeIdentifier: localeIdentifier,
            amountsHidden: amountsHidden, appLocked: appLocked, lockScreenOutput: lockScreenOutput, palette: palette)
    }
}
