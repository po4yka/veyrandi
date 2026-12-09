import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private enum BehaviorStoreFailure: Error { case unavailable }

private actor BehaviorStatisticsStore: NativeStatisticsStore {
    var stored = try! NativeStatisticsPreferences()  // swiftlint:disable:this force_try
    var failReads = false
    var failSaves = false
    func setFailures(reads: Bool, saves: Bool) { failReads = reads; failSaves = saves }
    func read() throws -> NativeStatisticsPreferences {
        if failReads { throw BehaviorStoreFailure.unavailable }
        return stored
    }
    func save(_ value: NativeStatisticsPreferences, expectedRevision: Revision) throws -> NativeStatisticsPreferences {
        if failSaves { throw BehaviorStoreFailure.unavailable }
        guard stored.revision == expectedRevision else { throw DomainValidationError.conflict }
        stored = try .init(
            sources: value.sources, profile: value.profile, facts: value.facts, revision: expectedRevision.advanced())
        return stored
    }
}

private actor BehaviorReader: NativeStatisticalSourceReader {
    var reads = 0
    func latest(_ source: NativeStatisticalSource, geography: String) throws -> NativeStatisticalTable {
        reads += 1
        return try .init(
            source: source, geography: geography, year: 2025, values: .monthlyAverage(ExactDecimal("630.7")),
            release: "r\(reads)", retrievedAt: Date())
    }
}

private final class ReentrantReader: NativeStatisticalSourceReader, @unchecked Sendable {
    var during: (@MainActor () async -> Void)?
    private(set) var reads = 0
    func latest(_ source: NativeStatisticalSource, geography: String) async throws -> NativeStatisticalTable {
        reads += 1
        if let during { await during() }
        return try .init(
            source: source, geography: geography, year: 2025, values: .monthlyAverage(ExactDecimal("630.7")),
            release: "r", retrievedAt: Date())
    }
}

private final class AreaChangeReader: NativeStatisticalSourceReader, @unchecked Sendable {
    var during: (@MainActor () async -> Void)?
    private(set) var reads = 0
    func latest(_ source: NativeStatisticalSource, geography: String) async throws -> NativeStatisticalTable {
        reads += 1
        if reads == 1, let during { await during() }
        let cuts = try (1...9).map { try ExactDecimal("\($0 * 1000)") }
        return try .init(
            source: source, geography: geography, year: 2025, values: .deciles(cuts), release: "r\(reads)",
            retrievedAt: Date())
    }
}

@Suite("Native statistics session behavior")
@MainActor
struct NativeStatisticsSessionBehaviorTests {
    @Test("A failed load shows the failure, changes nothing, and a later load clears it")
    func loadFailure() async throws {
        let store = BehaviorStatisticsStore()
        await store.setFailures(reads: true, saves: false)
        let session = NativeStatisticsSession(store: store, reader: BehaviorReader(), now: Date.init)
        await session.load()
        #expect(session.failed)
        #expect(session.value == nil)
        #expect(await session.turnOn(.geostat, geography: "GE") == false)
        #expect(await session.saveProfile(nil) == false)
        await store.setFailures(reads: false, saves: false)
        await session.load()
        #expect(!session.failed)
        #expect(session.value != nil)
    }

    @Test("Turning on the same area again sends no second read")
    func turnOnSameArea() async throws {
        let reader = BehaviorReader()
        let session = NativeStatisticsSession(store: BehaviorStatisticsStore(), reader: reader, now: Date.init)
        await session.load()
        #expect(await session.turnOn(.geostat, geography: "GE"))
        #expect(await session.turnOn(.geostat, geography: "GE"))
        #expect(await reader.reads == 1)
    }

    @Test("An area that the source does not have is refused and nothing is stored")
    func unknownArea() async throws {
        let store = BehaviorStatisticsStore()
        let reader = BehaviorReader()
        let session = NativeStatisticsSession(store: store, reader: reader, now: Date.init)
        await session.load()
        #expect(await session.turnOn(.geostat, geography: "ZZ") == false)
        #expect(session.failed)
        #expect(await store.stored.sources.isEmpty)
        #expect(await reader.reads == 0)
    }

    @Test("Without a reader a source can be turned on but is never read")
    func noReader() async throws {
        let session = NativeStatisticsSession(store: BehaviorStatisticsStore(), now: Date.init)
        await session.load()
        #expect(await session.turnOn(.geostat, geography: "GE") == false)
        #expect(session.value?.state(.geostat)?.table == nil)
        #expect(await session.refresh(.geostat) == false)
    }

    @Test("A read of a source that is off sends nothing")
    func refreshOff() async throws {
        let reader = BehaviorReader()
        let session = NativeStatisticsSession(store: BehaviorStatisticsStore(), reader: reader, now: Date.init)
        await session.load()
        #expect(await session.refresh(.geostat) == false)
        #expect(await reader.reads == 0)
    }

    @Test("A source read on an earlier day is read again, one read today is enough")
    func refreshIfOldNextDay() async throws {
        let reader = BehaviorReader()
        let clock = StatisticsTestClock(Date(timeIntervalSince1970: 1_780_000_000))
        let session = NativeStatisticsSession(store: BehaviorStatisticsStore(), reader: reader, now: clock.read)
        await session.load()
        await session.turnOn(.geostat, geography: "GE")
        let checked = try #require(session.value?.state(.geostat)?.checkedAt)
        await session.refreshIfOld()
        #expect(await reader.reads == 1)
        clock.advance(to: checked.addingTimeInterval(2 * 24 * 60 * 60))
        await session.refreshIfOld()
        #expect(await reader.reads == 2)
        #expect(session.value?.state(.geostat)?.table?.release == "r2")
    }

    @Test("An area chosen while the first read waits gets its own table and no failure")
    func areaChangeDuringRead() async throws {
        let reader = AreaChangeReader()
        let session = NativeStatisticsSession(store: BehaviorStatisticsStore(), reader: reader, now: Date.init)
        await session.load()
        reader.during = { await session.turnOn(.eurostat, geography: "DE") }
        #expect(await session.turnOn(.eurostat, geography: "EU27_2020"))
        let state = try #require(session.value?.state(.eurostat))
        #expect(state.geography == "DE" && state.table?.geography == "DE")
        #expect(session.readFailures.isEmpty && !session.failed)
        #expect(reader.reads == 2 && session.reading.isEmpty)
    }

    @Test("A second read of a source during its read is refused")
    func readInProgress() async throws {
        let reader = ReentrantReader()
        let session = NativeStatisticsSession(store: BehaviorStatisticsStore(), reader: reader, now: Date.init)
        await session.load()
        await session.turnOn(.geostat, geography: "GE")
        var nested: Bool?
        var readingDuring: Set<NativeStatisticalSource> = []
        reader.during = {
            readingDuring = session.reading
            nested = await session.refresh(.geostat)
        }
        #expect(await session.refresh(.geostat))
        #expect(nested == false)
        #expect(readingDuring == [.geostat])
        #expect(reader.reads == 2)
        #expect(session.reading.isEmpty)
    }

    @Test("The income profile is saved, replaced, and cleared")
    func profile() async throws {
        let store = BehaviorStatisticsStore()
        let session = NativeStatisticsSession(store: store, now: Date.init)
        await session.load()
        let profile = try NativeIncomeProfile(
            monthlyHouseholdIncome: Money("3000", currency: .eur), adults: 2, children: 1)
        #expect(await session.saveProfile(profile))
        #expect(session.value?.profile == profile)
        #expect(await store.stored.profile == profile)
        #expect(await session.saveProfile(nil))
        #expect(session.value?.profile == nil)
        #expect(await store.stored.revision != .initial)
    }

    @Test("A saved fact keeps its release and the source it came from, and removing it drops only that fact")
    func retainAndRemove() async throws {
        let reader = BehaviorReader()
        let store = BehaviorStatisticsStore()
        let session = NativeStatisticsSession(store: store, reader: reader, now: Date.init)
        await session.load()
        await session.turnOn(.geostat, geography: "GE")
        let table = try #require(session.value?.state(.geostat)?.table)
        #expect(await session.retain(.timesAverage(try ExactDecimal("1.2")), from: table))
        #expect(await session.retain(.lowerIncomeShare(lower: 10, upper: 20), from: table))
        let facts = try #require(session.value?.facts)
        #expect(facts.count == 2)
        #expect(facts[0].release == table.release && facts[0].source == .geostat && facts[0].year == 2025)
        #expect(facts[0].geography == "GE")
        #expect(session.value?.isOld(facts[0]) == false)
        #expect(await session.remove(facts[0]))
        #expect(session.value?.facts == [facts[1]])
        #expect(await store.stored.facts == [facts[1]])
    }

    @Test("A failed save keeps the shown value and sets the failure until a save works")
    func saveFailure() async throws {
        let store = BehaviorStatisticsStore()
        let session = NativeStatisticsSession(store: store, now: Date.init)
        await session.load()
        let before = session.value
        await store.setFailures(reads: false, saves: true)
        let profile = try NativeIncomeProfile(
            monthlyHouseholdIncome: Money("100", currency: .eur), adults: 1, children: 0)
        #expect(await session.saveProfile(profile) == false)
        #expect(session.failed)
        #expect(session.value == before)
        #expect(!session.isSaving)
        await store.setFailures(reads: false, saves: false)
        #expect(await session.saveProfile(profile))
        #expect(!session.failed)
    }

    @Test("A stale revision is refused: the person's value is not overwritten")
    func staleRevision() async throws {
        let store = BehaviorStatisticsStore()
        let first = NativeStatisticsSession(store: store, now: Date.init)
        let second = NativeStatisticsSession(store: store, now: Date.init)
        await first.load()
        await second.load()
        let profile = try NativeIncomeProfile(
            monthlyHouseholdIncome: Money("100", currency: .eur), adults: 1, children: 0)
        #expect(await first.saveProfile(profile))
        #expect(await second.saveProfile(nil) == false)
        #expect(second.failed)
        #expect(await store.stored.profile == profile)
    }
}

final class StatisticsTestClock: Sendable {
    private let value: Mutex<Date>
    init(_ instant: Date) { value = Mutex(instant) }
    func read() -> Date { value.withLock { $0 } }
    func advance(to instant: Date) { value.withLock { $0 = instant } }
}
