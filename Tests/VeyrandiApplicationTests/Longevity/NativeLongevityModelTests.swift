import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeLongevityModelTests {
    private let store = NativeLongevityFixture.store()
    private let utc = TimeZone(identifier: "UTC") ?? .gmt
    private let berlin = TimeZone(identifier: "Europe/Berlin") ?? .gmt

    private func model(version: String = "TEST-2023") throws -> NativeLongevityModel {
        NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables(version: version))
    }

    private func firstOfJuly(_ year: Int = 2026, day: Int = 1) -> Date {
        NativeLongevityFixture.instant(year, 7, day, zone: utc)
    }

    private func gap(_ model: NativeLongevityModel, year: Int = 2026) throws -> LongevityGap? {
        let day = try FinancialDate(year: year, month: 7, day: 1)
        guard case .failure(let gap) = model.estimate(on: day) else { return nil }
        return gap
    }

    private func saved() throws -> NativeLongevityModel {
        var model = try model()
        #expect(
            model.save(
                LongevityProfile(country: "AA", birthYear: 1990, choice: .combined), now: firstOfJuly(), zone: utc)
                == nil)
        return model
    }

    @Test func noProfileGivesNoEstimateAndNoCount() throws {
        let model = try model()
        #expect(model.profile == nil)
        #expect(try gap(model) == .noProfile)
        #expect(model.count == nil)
        #expect(model.remainingDays(now: firstOfJuly()) == nil)
    }

    @Test func minimalProfileIsSavedAndUsesTheBaselineTable() throws {
        _ = try saved()
        let relaunched = try model()
        #expect(relaunched.profile == LongevityProfile(country: "AA", birthYear: 1990, choice: .combined))
        #expect(relaunched.profile?.source == .unitedNations && relaunched.profile?.basis == .period)
        #expect(relaunched.record.profile?.source == "un" && relaunched.record.profile?.basis == "period")
        let estimate = try relaunched.estimate(on: FinancialDate(year: 2026, month: 7, day: 1)).get()
        #expect(estimate.lowYears == 30 && estimate.medianYears == 40 && estimate.highYears == 50)
        #expect(estimate.models.isEmpty)
        #expect(estimate.unadjustedAges.isEmpty)
        #expect(relaunched.record.showsCount)
        #expect(!relaunched.saveFailed)
    }

    @Test func lifestyleLevelsSurviveReopening() throws {
        var model = try model()
        let profile = LongevityProfile(
            country: "AA", birthYear: 1990, choice: .combined, levels: [.smoking: "current"])
        #expect(model.save(profile, now: firstOfJuly(), zone: utc) == nil)
        #expect(try self.model().profile?.levels == profile.levels)
    }

    @Test func changedProfileReplacesTheSavedOne() throws {
        var model = try saved()
        #expect(
            model.save(
                LongevityProfile(country: "BB", birthYear: 1985, choice: .combined), now: firstOfJuly(), zone: utc)
                == nil)
        #expect(try self.model().profile == LongevityProfile(country: "BB", birthYear: 1985, choice: .combined))
    }

    @Test func deletedProfileRemovesTheEstimateAndTheCount() throws {
        var model = try saved()
        model.delete()
        let relaunched = try self.model()
        #expect(relaunched.profile == nil)
        #expect(relaunched.count == nil)
        #expect(try gap(relaunched) == .noProfile)
        let stored = try String(contentsOf: store.url, encoding: .utf8)
        #expect(!stored.contains("1990"))
        #expect(!stored.contains("AA"))
    }

    @Test(arguments: [2027, 1915, 2031])
    func invalidBirthYearIsNotSaved(year: Int) throws {
        var model = try model()
        let result = model.save(
            LongevityProfile(country: "AA", birthYear: year, choice: .combined), now: firstOfJuly(), zone: utc)
        #expect(result == .birthYear)
        #expect(model.profile == nil)
        #expect(try self.model().profile == nil)
    }

    @Test func oldestAndYoungestEntryAgesAreSaved() throws {
        var model = try model()
        #expect(
            model.save(
                LongevityProfile(country: "AA", birthYear: 1916, choice: .combined), now: firstOfJuly(), zone: utc)
                == nil)
        #expect(
            model.save(
                LongevityProfile(country: "AA", birthYear: 2026, choice: .combined), now: firstOfJuly(), zone: utc)
                == nil)
    }

    @Test func invalidBirthYearKeepsTheEarlierProfile() throws {
        var model = try saved()
        let result = model.save(
            LongevityProfile(country: "AA", birthYear: 2090, choice: .combined), now: firstOfJuly(), zone: utc)
        #expect(result == .birthYear)
        #expect(model.profile?.birthYear == 1990)
        #expect(model.count?.days == 14_610)
    }

    @Test func countryWithoutACombinedTableOffersFemaleAndMale() throws {
        var model = try model()
        #expect(model.choices(for: "CC") == [.female, .male])
        #expect(
            model.save(
                LongevityProfile(country: "CC", birthYear: 1990, choice: .combined), now: firstOfJuly(), zone: utc)
                == .choice)
        #expect(
            model.save(LongevityProfile(country: "CC", birthYear: 1990, choice: .female), now: firstOfJuly(), zone: utc)
                == nil)
        #expect(
            model.save(LongevityProfile(country: "", birthYear: 1990, choice: .female), now: firstOfJuly(), zone: utc)
                == .country)
    }

    @Test func unsupportedCountryIsSavedWithAnUnavailableEstimate() throws {
        var model = try model()
        #expect(
            model.save(
                LongevityProfile(country: "ZZ", birthYear: 1990, choice: .combined), now: firstOfJuly(), zone: utc)
                == nil)
        #expect(try gap(model) == .unsupportedCountry)
        #expect(model.count == nil)
        #expect(model.remainingDays(now: firstOfJuly()) == nil)
    }

    @Test func countStartsFromTheMedianWithItsRangeAndDate() throws {
        let model = try saved()
        let count = try #require(model.count)
        #expect(count.days == 14_610)
        #expect(count.lowYears == 30 && count.medianYears == 40 && count.highYears == 50)
        #expect(count.calculated == (try FinancialDate(year: 2026, month: 7, day: 1)))
        #expect(model.remainingDays(now: firstOfJuly()) == 14_610)
        #expect(model.remainingDays(now: firstOfJuly(day: 2)) == 14_609)
    }

    @Test func countContinuesAcrossABirthdayAfterARelaunch() throws {
        _ = try saved()
        var relaunched = try model()
        relaunched.refresh(now: firstOfJuly(2027), zone: utc)
        #expect(relaunched.remainingDays(now: firstOfJuly(2027)) == 14_245)
        #expect(relaunched.count?.calculated == (try FinancialDate(year: 2026, month: 7, day: 1)))
        let estimate = try relaunched.estimate(on: FinancialDate(year: 2027, month: 7, day: 1)).get()
        #expect(estimate.age == 37)
    }

    @Test func profileRevisionRestartsTheCount() throws {
        var model = try saved()
        let edit = NativeLongevityFixture.instant(2026, 9, 3, zone: utc)
        #expect(
            model.save(LongevityProfile(country: "BB", birthYear: 1990, choice: .combined), now: edit, zone: utc) == nil
        )
        let count = try #require(model.count)
        #expect(count.days == 7_305)
        #expect(count.medianYears == 20)
        #expect(count.calculated == (try FinancialDate(year: 2026, month: 9, day: 3)))
        #expect(model.remainingDays(now: edit) == 7_305)
    }

    @Test func sameInputsSavedAgainKeepTheCount() throws {
        var model = try saved()
        let later = NativeLongevityFixture.instant(2026, 9, 3, zone: utc)
        #expect(
            model.save(LongevityProfile(country: "AA", birthYear: 1990, choice: .combined), now: later, zone: utc)
                == nil)
        #expect(model.count?.calculated == (try FinancialDate(year: 2026, month: 7, day: 1)))
    }

    @Test func dataRevisionRestartsTheCount() throws {
        _ = try saved()
        var revised = try model(version: "TEST-2024")
        let later = NativeLongevityFixture.instant(2026, 9, 3, zone: utc)
        #expect(revised.remainingDays(now: later) == 14_610 - 64)
        revised.refresh(now: later, zone: utc)
        #expect(revised.count?.calculated == (try FinancialDate(year: 2026, month: 9, day: 3)))
        #expect(revised.remainingDays(now: later) == 14_610)
        #expect(revised.record.count?.version == "TEST-2024")
    }

    @Test func daylightSavingTransitionCountsOneCalendarDay() throws {
        var model = try model()
        let before = NativeLongevityFixture.instant(2026, 3, 28, hour: 23, minute: 30, zone: berlin)
        #expect(
            model.save(LongevityProfile(country: "AA", birthYear: 1990, choice: .combined), now: before, zone: berlin)
                == nil)
        let start = try #require(model.remainingDays(now: before))
        let shortDay = NativeLongevityFixture.instant(2026, 3, 29, hour: 23, minute: 30, zone: berlin)
        #expect(shortDay.timeIntervalSince(before) == 23 * 3600)
        #expect(model.remainingDays(now: shortDay) == start - 1)
        let longDayStart = NativeLongevityFixture.instant(2026, 10, 25, hour: 0, minute: 30, zone: berlin)
        let longDayEnd = NativeLongevityFixture.instant(2026, 10, 25, hour: 23, minute: 59, zone: berlin)
        #expect(model.remainingDays(now: longDayStart) == model.remainingDays(now: longDayEnd))
    }

    @Test func countUsesTheSavedZoneAfterTravel() throws {
        var model = try saved()
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        model.refresh(now: firstOfJuly(day: 2), zone: tokyo)
        #expect(model.record.count?.zone == utc.identifier)
        #expect(model.remainingDays(now: firstOfJuly(day: 2)) == 14_609)
    }

    @Test func exhaustedCountStaysAtZeroAndTheEstimateStays() throws {
        var model = try model()
        #expect(
            model.save(
                LongevityProfile(country: "AA", birthYear: 1920, choice: .combined), now: firstOfJuly(), zone: utc)
                == nil)
        let start = try #require(model.count?.days)
        let far = NativeLongevityFixture.instant(2029, 7, 1, zone: utc)
        #expect(start == 1_096)
        #expect(model.remainingDays(now: far) == 0)
        #expect(try model.estimate(on: FinancialDate(year: 2029, month: 7, day: 1)).get().age == 109)
    }

    @Test func hiddenCountKeepsTheProfileAndContinuesFromTheOriginalDate() throws {
        var model = try saved()
        model.setShowsCount(false)
        var relaunched = try self.model()
        #expect(!relaunched.record.showsCount)
        #expect(relaunched.profile != nil)
        #expect(try relaunched.estimate(on: FinancialDate(year: 2026, month: 7, day: 2)).get().medianYears == 40)
        relaunched.setShowsCount(true)
        #expect(relaunched.remainingDays(now: firstOfJuly(day: 2)) == 14_609)
    }

    @Test func skippedOfferIsRememberedWithNoProfile() throws {
        var model = try model()
        #expect(model.offersProfile)
        model.answerOffer()
        let relaunched = try self.model()
        #expect(!relaunched.offersProfile)
        #expect(relaunched.profile == nil)
    }

    @Test func deletedProfileIsNotOfferedAgain() throws {
        var model = try saved()
        #expect(!model.offersProfile)
        model.delete()
        #expect(model.profile == nil)
        #expect(!model.offersProfile)
    }

    @Test func overviewOfferIsRememberedAfterTheProfileIsDeleted() throws {
        var model = try saved()
        model.markOverviewOffered()
        model.delete()
        #expect(try self.model().record.overviewOffered)
    }

    @Test func profileFileStaysOutOfDeviceBackup() throws {
        _ = try saved()
        let folder = store.url.deletingLastPathComponent()
        #expect(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["profile.json"])
    }

    @Test func failedSaveKeepsTheEarlierState() throws {
        let blocked = FileManager.default.temporaryDirectory.appending(path: "longevity-\(UUID().uuidString)")
        try Data().write(to: blocked)
        var model = NativeLongevityModel(
            store: NativeLongevityStore(
                url: blocked.appending(path: "profile.json"), documents: NativeProtectedDocuments(),
                decode: NativeEurostatMortality.release),
            tables: try NativeLongevityFixture.tables())
        #expect(
            model.save(
                LongevityProfile(country: "AA", birthYear: 1990, choice: .combined), now: firstOfJuly(), zone: utc)
                == nil)
        #expect(model.saveFailed)
        #expect(model.profile == nil)
    }
}
