import Foundation
import Testing
import VeyrandiCore

struct TimeUseTests {
    private func table(
        country: String = "AA", choice: LifeTableChoice = .combined, count: Int? = nil,
        bands: [(Int, Int, Int)] = [(15, 480, 300), (55, 480, 300), (65, 480, 420), (75, 540, 450)]
    ) throws -> TimeUseTable {
        try TimeUseTable(
            country: country, choice: choice, source: "Eurostat", wave: 2020, dataset: "tus_20age", count: count,
            bands: bands.map { try TimeUseBand(from: $0.0, sleepMinutes: $0.1, leisureMinutes: $0.2) })
    }

    private func denominator(
        _ base: LifeTimeBase, age: Int = 30, tables: [TimeUseTable], sleep: Int? = nil
    ) throws -> LifeTimeDenominator {
        try LifeTimeDenominator.resolve(
            base: base, profile: LongevityFixture.profile(age: age), age: age, tables: tables,
            personalSleepMinutes: sleep
        ).get()
    }

    private func hours(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }

    @Test func allHoursKeepTheCalendarYear() throws {
        let all = LifeTimeDenominator.allHours
        #expect(try all.hours(from: 30, years: ExactDecimal(integer: 1)) == (try hours("8766")))
        #expect(try all.hours(from: 30, years: ExactDecimal("0.5")) == (try hours("4383")))
    }

    @Test func largeYearCountsDoNotConvertToAnIntegerOrIterateByYear() throws {
        let count = try ExactDecimal("9223372036854775808")
        let expected = try hours("80852079275068964732928")
        #expect(try LifeTimeDenominator.allHours.hours(from: 30, years: count) == expected)
    }

    @Test func zeroFreeTimeLeavesTheShareUnavailable() throws {
        let free = try denominator(.freeHours, tables: [try table(bands: [(15, 480, 0)])])
        let share = try LifeTimeShare(hours: hours("24"), estimate: LongevityFixture.rangeEstimate(), denominator: free)
        #expect(share.percent == nil)
    }

    @Test func shareInWakingHours() throws {
        let waking = try denominator(.wakingHours, tables: [try table(bands: [(15, 480, 300)])])
        let share = try LifeTimeShare(
            hours: hours("4383"), estimate: LongevityFixture.rangeEstimate(), denominator: waking)
        #expect(share.percent == (try ExactDecimal("1.5"))...(try ExactDecimal("2.5")))
    }

    @Test func freeHoursAcrossTwoBands() throws {
        let free = try denominator(.freeHours, age: 60, tables: [try table(bands: [(15, 480, 300), (65, 480, 420)])])
        #expect(try free.hours(from: 60, years: ExactDecimal(integer: 10)) == (try hours("21915")))
    }

    @Test func partYearUsesTheBandOfThatYear() throws {
        let free = try denominator(.freeHours, age: 64, tables: [try table(bands: [(15, 480, 300), (65, 480, 420)])])
        let expected = try hours("300").adding(hours("210")).multiplied(by: hours("6.0875"))
        #expect(try free.hours(from: 64, years: ExactDecimal("1.5")) == expected)
    }

    @Test func topBandCoversEachLaterAge() throws {
        let free = try denominator(.freeHours, age: 80, tables: [try table()])
        #expect(free.minutesPerDay(at: 80) == 450)
        #expect(free.minutesPerDay(at: 104) == 450)
        #expect(try free.hours(from: 80, years: ExactDecimal(integer: 2)) == (try hours("5478.75")))
    }

    @Test func usSleepAppliesToEveryBand() throws {
        let american = try table(bands: [(15, 540, 300), (20, 540, 270), (25, 540, 270), (75, 540, 450)])
        let waking = try denominator(.wakingHours, tables: [american])
        #expect([30, 50, 90].map(waking.minutesPerDay(at:)) == [900, 900, 900])
    }

    @Test func countryWithoutDataUsesTheEstimateOfTheSex() throws {
        let estimate = try table(country: TimeUseTable.estimateCountry, count: 11, bands: [(15, 500, 280)])
        let other = try table(country: TimeUseTable.estimateCountry, choice: .male, count: 11, bands: [(15, 470, 300)])
        let waking = try denominator(.wakingHours, tables: [other, estimate])
        #expect(waking.table?.isEstimate == true)
        #expect(waking.table?.count == 11)
        #expect(waking.minutesPerDay(at: 40) == 940)
    }

    @Test func youngerThanFifteenHasNoTimeUseBase() throws {
        let result = LifeTimeDenominator.resolve(
            base: .wakingHours, profile: LongevityFixture.profile(age: 14), age: 14, tables: [try table()],
            personalSleepMinutes: nil)
        #expect(result == .failure(.ageBelowSurvey))
        let missing = LifeTimeDenominator.resolve(
            base: .freeHours, profile: LongevityFixture.profile(age: 30), age: 30, tables: [],
            personalSleepMinutes: nil)
        #expect(missing == .failure(.noTable))
    }

    @Test func defaultBaseIsAllHours() throws {
        #expect(try denominator(.allHours, tables: [try table()]) == .allHours)
    }

    @Test func personalSleepReplacesTheBandSleepOfTheWakingBaseOnly() throws {
        let waking = try denominator(.wakingHours, tables: [try table()], sleep: 420)
        #expect([30, 70, 90].map(waking.minutesPerDay(at:)) == [1020, 1020, 1020])
        let free = try denominator(.freeHours, tables: [try table()], sleep: 420)
        #expect(free.personalSleepMinutes == nil)
    }

    @Test func invalidTablesAreRejected() throws {
        #expect(throws: DomainValidationError.self) { try table(bands: [(20, 480, 300)]) }
        #expect(throws: DomainValidationError.self) { try table(bands: [(15, 480, 300), (15, 480, 300)]) }
        #expect(throws: DomainValidationError.self) { try table(count: 3) }
        #expect(throws: DomainValidationError.self) { try table(country: TimeUseTable.estimateCountry) }
        #expect(throws: DomainValidationError.self) {
            try TimeUseBand(from: 15, sleepMinutes: 1000, leisureMinutes: 500)
        }
    }

    private func nights(_ count: Int, hours: Double, calendar: Calendar, now: Date) -> [DateInterval] {
        (1...count).map { night in
            let start = calendar.startOfDay(for: now).addingTimeInterval(Double(-night) * 86400 + 23 * 3600)
            return DateInterval(start: start, duration: hours * 3600)
        }
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    @Test func sleepFromAppleHealthIsTheMeanOfNightsWithSamples() throws {
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 10)))
        let samples = nights(20, hours: 7, calendar: calendar, now: now)
        let overlap = DateInterval(start: samples[0].start.addingTimeInterval(3600), duration: 3600)
        let old = DateInterval(start: now.addingTimeInterval(-40 * 86400), duration: 10 * 3600)
        #expect(PersonalSleep.meanMinutes(asleep: samples + [overlap, old], now: now, calendar: calendar) == 420)
    }

    @Test func tooFewNightsGiveNoPersonalSleep() throws {
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 5, hour: 10)))
        let few = nights(10, hours: 7, calendar: calendar, now: now)
        #expect(PersonalSleep.meanMinutes(asleep: few, now: now, calendar: calendar) == nil)
        let enough = nights(14, hours: 8, calendar: calendar, now: now)
        #expect(PersonalSleep.meanMinutes(asleep: enough, now: now, calendar: calendar) == 480)
    }
}
