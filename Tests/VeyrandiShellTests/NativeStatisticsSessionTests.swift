import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private actor MemoryStatisticsStore: NativeStatisticsStore {
    var stored = try! NativeStatisticsPreferences()  // swiftlint:disable:this force_try
    func read() -> NativeStatisticsPreferences { stored }
    func save(_ value: NativeStatisticsPreferences, expectedRevision: Revision) throws -> NativeStatisticsPreferences {
        guard stored.revision == expectedRevision else { throw DomainValidationError.conflict }
        stored = try .init(
            sources: value.sources, profile: value.profile, facts: value.facts, revision: expectedRevision.advanced())
        return stored
    }
}

/// Counts the reads of each source; `failing` sources throw.
private actor CountingReader: NativeStatisticalSourceReader {
    var reads: [NativeStatisticalSource] = []
    var failing: Set<NativeStatisticalSource> = []
    func fail(_ source: NativeStatisticalSource) { failing.insert(source) }
    func latest(_ source: NativeStatisticalSource, geography: String) throws -> NativeStatisticalTable {
        reads.append(source)
        if failing.contains(source) { throw URLError(.notConnectedToInternet) }
        return try .init(
            source: source, geography: geography, year: 2025, values: .monthlyAverage(ExactDecimal("630.7")),
            release: "r1", retrievedAt: Date())
    }
}

/// Runs `during` inside the read, before it answers.
private final class HookReader: NativeStatisticalSourceReader, @unchecked Sendable {
    var during: (@MainActor () async -> Void)?
    func latest(_ source: NativeStatisticalSource, geography: String) async throws -> NativeStatisticalTable {
        if let during { await during() }
        return try .init(
            source: source, geography: geography, year: 2025, values: .monthlyAverage(ExactDecimal("630.7")),
            release: "r2", retrievedAt: Date())
    }
}

@Suite("Native statistics session")
@MainActor
struct NativeStatisticsSessionTests {
    @Test("A source is read only after it is turned on; off drops its table and sends nothing more")
    func onAndOff() async throws {
        let store = MemoryStatisticsStore(), reader = CountingReader()
        let session = NativeStatisticsSession(store: store, reader: reader)
        await session.load()
        await session.refreshIfOld()
        #expect(await reader.reads.isEmpty)
        #expect(await session.turnOn(.geostat, geography: "GE"))
        #expect(await reader.reads == [.geostat])
        #expect(session.value?.state(.geostat)?.table?.year == 2025)
        // Read today already: no second request.
        await session.refreshIfOld()
        #expect(await reader.reads == [.geostat])
        #expect(await session.turnOff(.geostat))
        #expect(session.value?.sources.isEmpty == true)
        await session.refreshIfOld()
        #expect(await reader.reads == [.geostat])
        #expect(await store.stored.sources.isEmpty)
    }

    @Test("A source turned off during its read stays off; the answer is not kept")
    func offDuringRead() async throws {
        let store = MemoryStatisticsStore(), reader = HookReader()
        let session = NativeStatisticsSession(store: store, reader: reader)
        await session.load()
        await session.turnOn(.geostat, geography: "GE")
        reader.during = { await session.turnOff(.geostat) }
        #expect(await session.refresh(.geostat) == false)
        #expect(session.value?.sources.isEmpty == true)
        #expect(await store.stored.sources.isEmpty)
        #expect(session.reading.isEmpty)
    }

    @Test("A failed read keeps the last table and names the source")
    func failure() async throws {
        let reader = CountingReader()
        let session = NativeStatisticsSession(store: MemoryStatisticsStore(), reader: reader)
        await session.load()
        await session.turnOn(.geostat, geography: "GE")
        await reader.fail(.geostat)
        #expect(await session.refresh(.geostat) == false)
        #expect(session.readFailures == [.geostat])
        #expect(session.value?.state(.geostat)?.table?.release == "r1")
    }
}
