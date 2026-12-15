import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

private struct NightsSource: NativeSleepSource {
    var requested = true
    var hours = 7.0
    var refusal = false

    var isAvailable: Bool { true }
    func accessRequested() async -> Bool { requested }
    func requestAccess() async throws { if refusal { throw CocoaError(.userCancelled) } }

    func asleep(since start: Date) async throws -> [DateInterval] {
        (1...20).map { DateInterval(start: start.addingTimeInterval(Double($0) * 86400), duration: hours * 3600) }
    }
}

@MainActor
struct NativeLongevitySessionTests {
    private let zone = TimeZone(identifier: "UTC") ?? .gmt
    private let now = Date(timeIntervalSince1970: 1_782_907_200)

    private func session(
        birthYear: Int = 1990, base: LifeTimeBase = .allHours, sleep: (any NativeSleepSource)? = nil
    ) async throws -> NativeLongevitySession {
        let store = NativeLongevityStore(
            url: FileManager.default.temporaryDirectory.appending(path: "session-\(UUID().uuidString)")
                .appending(path: "profile.json"), documents: NativeProtectedDocuments(),
            decode: NativeEurostatMortality.release)
        let session = NativeLongevitySession(
            model: NativeLongevityModel(
                store: store, tables: try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release),
                timeUse: try NativeTimeUse.bundled()),
            sleep: sleep, now: { [now] in now })
        let profile = LongevityProfile(country: "DE", birthYear: birthYear, choice: .combined)
        let result = await session.save(profile, now: now, zone: zone)
        try #require(result == nil)
        try #require(session.model.profile == profile)
        await session.setBase(base)
        try #require(!session.model.saveFailed)
        try #require(session.model.storage == .loaded)
        try #require(session.model.base == base)
        return session
    }

    private var day: FinancialDate { get throws { try FinancialDate(year: 2026, month: 7, day: 1) } }

    @Test func wakingShareIsLargerThanTheAllHoursShare() async throws {
        let hours = ExactRational(ExactDecimal(integer: 8766))
        let fullDay = try await session()
        let awake = try await session(base: .wakingHours)
        let date = try day
        let all = try #require(fullDay.share(ofHours: hours, on: date))
        let waking = try #require(awake.share(ofHours: hours, on: date))
        let allPercent = try #require(all.percent)
        let wakingPercent = try #require(waking.percent)
        #expect(wakingPercent.lowerBound > allPercent.lowerBound)
        #expect(try awake.shareBase(on: day).base == .wakingHours)
    }

    @Test func aPersonYoungerThanFifteenGetsTheAllHoursShare() async throws {
        let young = try await session(birthYear: 2014, base: .freeHours)
        #expect(try young.denominator(on: day) == .failure(.ageBelowSurvey))
        #expect(try young.shareBase(on: day).base == .allHours)
    }

    @Test func noDayGivesNoBase() async throws {
        let session = try await session(base: .wakingHours)
        #expect(session.denominator(on: nil) == nil)
        #expect(session.shareBase(on: nil).base == .allHours)
        #expect(session.share(ofHours: ExactRational(ExactDecimal(integer: 1)), on: nil) == nil)
    }

    @Test func sleepLoadsOnlyForTheWakingBase() async throws {
        let free = try await session(base: .freeHours, sleep: NightsSource())
        await free.loadSleep()
        #expect(free.personalSleepMinutes == nil)
        let waking = try await session(base: .wakingHours, sleep: NightsSource())
        #expect(waking.canReadSleep)
        await waking.loadSleep()
        #expect(waking.sleepRequested)
        #expect(waking.personalSleepMinutes == 420)
        #expect(try waking.denominator(on: day).flatMap { try? $0.get() }?.personalSleepMinutes == 420)
        await waking.delete()
        #expect(waking.personalSleepMinutes == nil)
    }

    @Test func malformedResponseKeepsTheOriginalTables() async throws {
        let stored = try await session().model
        let reader = NativeLongevitySession(
            model: stored,
            retrieve: { day in try NativeEurostatMortality.release(data: Data("{}".utf8), retrieved: day) },
            now: { [now] in now })
        await reader.checkForNewerTables(zone: zone)
        #expect(reader.check == .failed)
        #expect(reader.model.tables.tables == stored.tables.tables)
        #expect(reader.model.record == stored.record)
    }

    @Test func aRefusedRequestKeepsTheSurvey() async throws {
        let session = try await session(base: .wakingHours, sleep: NightsSource(requested: false, refusal: true))
        await session.requestSleep()
        #expect(!session.sleepRequested)
        #expect(session.personalSleepMinutes == nil)
        let none = try await self.session(base: .wakingHours)
        #expect(!none.canReadSleep)
        await none.requestSleep()
        #expect(none.personalSleepMinutes == nil)
    }
}

private actor DelayedNights: NativeSleepSource {
    nonisolated let isAvailable = true
    private var resume: CheckedContinuation<Void, Never>?
    private var started: CheckedContinuation<Void, Never>?

    func waitUntilReading() async {
        if resume == nil { await withCheckedContinuation { started = $0 } }
    }

    func accessRequested() async -> Bool { true }
    func requestAccess() async throws {}
    func asleep(since start: Date) async throws -> [DateInterval] {
        await withCheckedContinuation {
            resume = $0
            started?.resume()
            started = nil
        }
        return try await NightsSource().asleep(since: start)
    }
    func finish() { resume?.resume(); resume = nil }
}

extension NativeLongevitySessionTests {
    @Test func reminderChangesPreserveOtherFieldsAndRespectOptOut() async throws {
        let profile = try await session()
        await profile.setReminder(.init(weekday: 1, hour: 9, minute: 0))
        async let weekday: Void = profile.setReminderWeekday(3)
        async let time: Void = profile.setReminderTime(hour: 11, minute: 30)
        _ = await (weekday, time)
        #expect(profile.model.record.reminder == .init(weekday: 3, hour: 11, minute: 30))
        await profile.setReminder(nil)
        await profile.setReminderWeekday(4)
        await profile.setReminderTime(hour: 8, minute: 15)
        #expect(profile.model.record.reminder == nil)
        await profile.delete()
        await profile.setReminder(.init(weekday: 7, hour: 7, minute: 30))
        await profile.setWidget(true)
        #expect(profile.model.record.reminder == nil)
        #expect(!profile.model.record.widget)
    }

    @Test func delayedSleepCannotRepopulateADeletedProfile() async throws {
        let nights = DelayedNights()
        let profile = try await session(base: .wakingHours, sleep: nights)
        let load = Task { await profile.loadSleep() }
        await nights.waitUntilReading()
        await profile.delete()
        await nights.finish()
        await load.value
        #expect(profile.model.profile == nil)
        #expect(profile.personalSleepMinutes == nil)
        #expect(!profile.sleepRequested)
    }
}
