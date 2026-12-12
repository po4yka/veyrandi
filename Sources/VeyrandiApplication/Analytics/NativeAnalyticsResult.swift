public import Foundation
public import VeyrandiCore

public struct NativeAnalyticsResult: Sendable {
    public let input: NativeAnalyticsInput
    public let report: NativeAnalyticsReport
    public let holdsImportedHistory: Bool
    public let snapshot: NativeOverviewSnapshot?
    public let places: NativePlacesReport?

    public init(
        input: NativeAnalyticsInput, instant: Date,
        placeReport: (NativeAnalyticsInput, [Place]) throws -> NativePlacesReport = NativePlacesProjection.calculate
    ) throws {
        try Task.checkCancellation()
        self.input = input
        report = try NativeAnalyticsProjection.calculate(input)
        holdsImportedHistory = input.read.ledger.events.contains {
            $0.metadata.state.isActive && $0.origin?.imported != nil
        }
        try Task.checkCancellation()
        snapshot = try Self.section("analytics chart") {
            let query = try NativeOverviewQuery(
                period: input.scope.chartPeriod(today: input.today), today: input.today,
                firstWeekday: input.scope.firstWeekday, reportingCurrency: input.reportingCurrency,
                rates: input.rates, valuationInstant: instant, timeZone: .current,
                includesImported: input.includesImported)
            return try NativeOverviewProjection.calculate(read: input.read, query: query)
        }
        try Task.checkCancellation()
        places = try Self.section("analytics places") {
            try placeReport(input, input.read.ledger.catalog.places)
        }
    }

    public func filtered(by filter: NativeAnalyticsFilter) throws -> NativeAnalyticsReport {
        guard !filter.isEmpty else { return report }
        return try NativeAnalyticsProjection.calculate(
            .init(
                read: input.read, scope: input.scope, today: input.today, reportingCurrency: input.reportingCurrency,
                rates: input.rates, filter: filter, includesImported: input.includesImported))
    }

    private static func section<Value>(_ name: String, _ calculate: () throws -> Value) throws -> Value? {
        do {
            return try calculate()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            NativeFailureLog.record(name, error)
            return nil
        }
    }
}
