import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeOverviewSampleDateTests {
    @Test(
        "The day of a new example is the latest 24th that is over in each time zone",
        arguments: [
            ("2026-12-24T15:00:00Z", "2026-11-24T12:00:00Z"), ("2026-12-25T11:59:59Z", "2026-11-24T12:00:00Z"),
            ("2026-12-25T12:00:00Z", "2026-12-24T12:00:00Z"), ("2026-12-25T18:00:00Z", "2026-12-24T12:00:00Z"),
            ("2027-01-24T18:00:00Z", "2026-12-24T12:00:00Z"),
            ("2026-12-31T23:59:59Z", "2026-12-24T12:00:00Z"), ("2027-01-02T08:00:00Z", "2026-12-24T12:00:00Z"),
            ("2027-03-23T23:00:00Z", "2027-02-24T12:00:00Z"),
        ])
    func latestReference(now: String, expected: String) throws {
        let day = try NativeOverviewSampleDataset.latestReference(before: Date(now, strategy: .iso8601))
        #expect(day == (try Date(expected, strategy: .iso8601)))
    }

    @Test("The example keeps its totals and its dates in each month", arguments: Array(0...18))
    func exampleKeepsItsTotals(monthsLater: Int) async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let instant = try #require(
            calendar.date(byAdding: .month, value: monthsLater, to: NativeOverviewSampleDataset.fixtureInstant))
        let scope = NativeOverviewScope(ownerID: .init(), spaceID: .init())
        let sample = try NativeOverviewSampleDataset(scope: scope, deviceID: UUID(), referenceInstant: instant)
        let today = sample.referenceDate
        #expect(today.day == 24)
        #expect((today.year * 12 + today.month) - (2026 * 12 + 9) == monthsLater)
        let seeded = try await sample.seed(
            repository: OverviewSampleRepository(scope: scope), overviewStore: OverviewSampleStore())
        let first = try FinancialDate(year: today.year, month: today.month, day: 1)
        let query = try NativeOverviewQuery(
            period: .init(start: first, end: .init(year: first.year, month: first.month, day: first.daysInMonth)),
            today: today, reportingCurrency: .eur, rates: sample.manualRates().map(\.basis),
            valuationInstant: instant, timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: seeded.read, query: query)
        #expect(snapshot.report.value?.totals.income.value == ExactRational(try ExactDecimal("3410")))
        #expect(snapshot.report.value?.totals.netSpending.value == ExactRational(try ExactDecimal("1430.9685")))
        #expect(snapshot.capital.assetTotal == (try Money("13801.5", currency: .eur)))
        #expect(snapshot.capital.monthChange == (try Money("2023.03", currency: .eur)))
        #expect(!snapshot.upcoming.isEmpty)
        let ledger = seeded.read.ledger
        #expect(ledger.capital.snapshots.map(\.date).max() == (try first.adding(days: -1)))
        #expect(ledger.events.allSatisfy { $0.dates.financialDate <= today && $0.dates.recordedAt <= instant })
        #expect(ledger.planning.repeatingPayments.count == 3)
        let work = try #require(seeded.state.workInsight)
        #expect(work.period.start == first)
        let trip = try #require(seeded.state.trips.first)
        #expect(trip.definition.dates.start == (try first.adding(days: first.daysInMonth + 2)))
    }
}
