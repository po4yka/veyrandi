import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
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
    ) throws -> NativeLongevitySession {
        let store = NativeLongevityStore(
            url: FileManager.default.temporaryDirectory.appending(path: "session-\(UUID().uuidString)")
                .appending(path: "profile.json"))
        let session = NativeLongevitySession(
            model: NativeLongevityModel(
                store: store, tables: try NativeLifeTables.bundled(), timeUse: try NativeTimeUse.bundled()),
            sleep: sleep, now: { [now] in now })
        let profile = LongevityProfile(country: "DE", birthYear: birthYear, choice: .combined)
        #expect(session.save(profile, now: now, zone: zone) == nil)
        session.setBase(base)
        return session
    }

    private var day: FinancialDate { get throws { try FinancialDate(year: 2026, month: 7, day: 1) } }

    @Test func wakingShareIsLargerThanTheAllHoursShare() throws {
        let hours = ExactRational(ExactDecimal(integer: 8766))
        let all = try #require(try session().share(ofHours: hours, on: day))
        let waking = try #require(try session(base: .wakingHours).share(ofHours: hours, on: day))
        let allPercent = try #require(all.percent)
        let wakingPercent = try #require(waking.percent)
        #expect(wakingPercent.lowerBound > allPercent.lowerBound)
        #expect(try session(base: .wakingHours).shareBase(on: day).base == .wakingHours)
    }

    @Test func aPersonYoungerThanFifteenGetsTheAllHoursShare() throws {
        let young = try session(birthYear: 2014, base: .freeHours)
        #expect(try young.denominator(on: day) == .failure(.ageBelowSurvey))
        #expect(try young.shareBase(on: day).base == .allHours)
    }

    @Test func noDayGivesNoBase() throws {
        let session = try session(base: .wakingHours)
        #expect(session.denominator(on: nil) == nil)
        #expect(session.shareBase(on: nil).base == .allHours)
        #expect(session.share(ofHours: ExactRational(ExactDecimal(integer: 1)), on: nil) == nil)
    }

    @Test func sleepLoadsOnlyForTheWakingBase() async throws {
        let free = try session(base: .freeHours, sleep: NightsSource())
        await free.loadSleep { now }
        #expect(free.personalSleepMinutes == nil)
        let waking = try session(base: .wakingHours, sleep: NightsSource())
        #expect(waking.canReadSleep)
        await waking.loadSleep { now }
        #expect(waking.sleepRequested)
        #expect(waking.personalSleepMinutes == 420)
        #expect(try waking.denominator(on: day).flatMap { try? $0.get() }?.personalSleepMinutes == 420)
        waking.delete()
        #expect(waking.personalSleepMinutes == nil)
    }

    @Test func aRefusedRequestKeepsTheSurvey() async throws {
        let session = try session(base: .wakingHours, sleep: NightsSource(requested: false, refusal: true))
        await session.requestSleep { now }
        #expect(!session.sleepRequested)
        #expect(session.personalSleepMinutes == nil)
        let none = try self.session(base: .wakingHours)
        #expect(!none.canReadSleep)
        await none.requestSleep { now }
        #expect(none.personalSleepMinutes == nil)
    }
}
