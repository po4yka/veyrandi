import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentRatesTests {
    private static let november = #"{"from":"2026-11-01","through":"2026-11-30","currency":"EUR"}"#

    @Test func aFeedThatThePersonTurnsOnConvertsTheNextReportAndPlan() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let dollars = try await fixture.addAccount("Travel card", currency: .usd)
        try await fixture.populateReadSections(unit: unit)
        try await fixture.expense("10", day: 27, unit: unit)
        try await fixture.expense("25", day: 27, unit: dollars)
        let server = fixture.server()
        let before = try #require(try await NativeAgentFixture.call(server, "report", Self.november).value)
        #expect(before["expenses"] == .null)
        #expect(!FileManager.default.fileExists(atPath: fixture.ratesURL.path))

        let store = try SwiftDataCurrencyStore(storeURL: fixture.ratesURL)
        let saved = try await store.saveFeed(state(day: 26), expectedRevision: .initial)
        let report = try #require(try await NativeAgentFixture.call(server, "report", Self.november).value)
        #expect(report["expenses"] == "30")
        #expect(report["estimated"]?["expenses"] == true)
        #expect(report["reason"] == .null)
        let plans = try #require(try await NativeAgentFixture.call(server, "plans").value)
        let budget = try #require(plans["budgets"]?.items?.first)
        #expect(budget["spent"] == "30")
        #expect(budget["remaining"] == "120")
        #expect(budget["estimated"] == true)

        _ = try await store.saveFeed(nil, expectedRevision: saved.revision)
        let off = try #require(try await NativeAgentFixture.call(server, "report", Self.november).value)
        #expect(off["expenses"] == .null)
    }

    @Test func aRateThatIsNewerThanTheRecordConvertsTheRecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let dollars = try await fixture.addAccount("Travel card", currency: .usd)
        try await fixture.expense("25", day: 20, unit: dollars)
        _ = try await SwiftDataCurrencyStore(storeURL: fixture.ratesURL)
            .saveFeed(state(day: 26), expectedRevision: .initial)
        let report = try #require(
            try await NativeAgentFixture.call(fixture.server(), "report", Self.november).value)
        #expect(report["expenses"] == "20")
    }

    @Test func anUnreadableRateFileKeepsTheTotalsThatNeedNoRate() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.expense("10", day: 2, unit: unit)
        try FileManager.default.createDirectory(at: fixture.ratesURL, withIntermediateDirectories: true)
        let report = try #require(
            try await NativeAgentFixture.call(fixture.server(), "report", Self.november).value)
        #expect(report["expenses"] == "10")
    }

    private func state(day: Int) throws -> NativeRateFeedState {
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
            provenance: .init(
                source: NativeRateFeed.ecb.provenance, date: .init(year: 2026, month: 11, day: day),
                observedAt: NativeAgentFixture.instant))
        return try NativeRateFeedState(feed: .ecb, rates: [rate], updatedAt: NativeAgentFixture.instant)
    }
}
