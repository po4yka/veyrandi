import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct FakeSleep: NativeSleepSource {
    var isAvailable = true
    var requested = true
    var nights = 0
    var hours = 7.0
    var fails = false

    func accessRequested() async -> Bool { requested }
    func requestAccess() async throws {}

    func asleep(since start: Date) async throws -> [DateInterval] {
        if fails { throw CocoaError(.featureUnsupported) }
        guard nights > 0 else { return [] }
        return (1...nights).map { night in
            DateInterval(
                start: start.addingTimeInterval(Double(31 - night) * 86400 + 11 * 3600), duration: hours * 3600)
        }
    }
}

struct NativeTimeUseTests {
    private let store = NativeLongevityFixture.store()
    private let utc = TimeZone(identifier: "UTC") ?? .gmt

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        return calendar
    }

    private var now: Date { NativeLongevityFixture.instant(2026, 7, 1, zone: utc) }

    private func model(birthYear: Int = 1990) throws -> NativeLongevityModel {
        var model = NativeLongevityModel(
            store: store, tables: try NativeLongevityFixture.tables(), timeUse: try NativeTimeUse.bundled())
        let profile = LongevityProfile(country: "AA", birthYear: birthYear, choice: .combined)
        #expect(model.save(profile, now: now, zone: utc) == nil)
        return model
    }

    @Test func bundledTableHasOneEntryForEachCountryAndSex() throws {
        let timeUse = try NativeTimeUse.bundled()
        #expect(timeUse.tables.count == 63)
        #expect(!timeUse.tables.contains { $0.country == "GB" || $0.country == "UK" })
        let german = try #require(timeUse.tables.first { $0.country == "DE" && $0.choice == .male })
        #expect((german.wave, german.dataset) == (2020, "tus_20age"))
        #expect(german.band(at: 50).sleepMinutes == 496)
        let french = try #require(timeUse.tables.first { $0.country == "FR" && $0.choice == .female })
        #expect((french.wave, french.dataset, french.bands.map(\.from)) == (2010, "tus_00age", [15, 20, 25, 45, 65]))
        let american = try #require(timeUse.tables.first { $0.country == "US" && $0.choice == .female })
        #expect((american.source, american.dataset, Set(american.bands.map(\.sleepMinutes))) == ("BLS", "ATUS", [548]))
        let estimates = timeUse.tables.filter(\.isEstimate)
        #expect(Set(estimates.map(\.choice)) == Set(LifeTableChoice.allCases))
        #expect(estimates.allSatisfy { $0.count == 11 && $0.wave == 2020 })
    }

    @Test func baseIsSavedAndDefaultsToAllHours() throws {
        var model = try model()
        #expect(model.base == .allHours)
        let day = try FinancialDate(year: 2026, month: 7, day: 1)
        #expect(model.denominator(on: day, personalSleepMinutes: nil) == .success(.allHours))
        model.setBase(.wakingHours)
        let relaunched = NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables())
        #expect(relaunched.base == .wakingHours)
        model.delete()
        #expect(model.base == .allHours)
    }

    @Test func countryWithoutTimeUseDataUsesTheEstimate() throws {
        var model = try model()
        model.setBase(.wakingHours)
        let denominator = try model.denominator(
            on: FinancialDate(year: 2026, month: 7, day: 1), personalSleepMinutes: nil
        ).get()
        #expect(denominator.table?.isEstimate == true)
        #expect(denominator.table?.count == 11)
        #expect(denominator.table?.choice == .combined)
    }

    @Test func youngerThanFifteenHasNoTimeUseBase() throws {
        var model = try model(birthYear: 2012)
        model.setBase(.freeHours)
        let day = try FinancialDate(year: 2026, month: 7, day: 1)
        #expect(model.denominator(on: day, personalSleepMinutes: nil) == .failure(.ageBelowSurvey))
    }

    @Test func sleepFromAppleHealth() async throws {
        #expect(await NativePersonalSleep.meanMinutes(from: FakeSleep(nights: 20), now: now, calendar: calendar) == 420)
    }

    @Test func tooFewNightsUseTheSurvey() async throws {
        #expect(await NativePersonalSleep.meanMinutes(from: FakeSleep(nights: 10), now: now, calendar: calendar) == nil)
    }

    @Test func accessNotAllowedUsesTheSurveyWithoutAnError() async throws {
        let declined = FakeSleep(nights: 0)
        #expect(await NativePersonalSleep.meanMinutes(from: declined, now: now, calendar: calendar) == nil)
        let notAsked = FakeSleep(requested: false, nights: 20)
        #expect(await NativePersonalSleep.meanMinutes(from: notAsked, now: now, calendar: calendar) == nil)
        let failing = FakeSleep(nights: 20, fails: true)
        #expect(await NativePersonalSleep.meanMinutes(from: failing, now: now, calendar: calendar) == nil)
        let unavailable = FakeSleep(isAvailable: false, nights: 20)
        #expect(await NativePersonalSleep.meanMinutes(from: unavailable, now: now, calendar: calendar) == nil)
    }
}
