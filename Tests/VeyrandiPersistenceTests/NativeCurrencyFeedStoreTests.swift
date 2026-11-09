import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// The feed choice and its rates survive a new store over the same file; turning the feed off drops its rates.
struct NativeCurrencyFeedStoreTests {
    @Test func theFeedAndItsRatesReturnFromTheFileAndOffDropsThem() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "feed-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "currency.sqlite")
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
            provenance: .init(
                source: NativeRateFeed.ecb.provenance, date: day, observedAt: Date(timeIntervalSince1970: 1)))
        let state = try NativeRateFeedState(feed: .ecb, rates: [rate], updatedAt: Date(timeIntervalSince1970: 2))
        let first = try SwiftDataCurrencyStore(storeURL: url)
        let saved = try await first.saveFeed(state, expectedRevision: .initial)
        let reread = try await SwiftDataCurrencyStore(storeURL: url).read()
        #expect(reread == saved)
        #expect(reread.feedState == state)
        #expect(reread.activeRates == [rate])
        let off = try await first.saveFeed(nil, expectedRevision: saved.revision)
        #expect(off.feed == nil && off.activeRates.isEmpty)
    }
}
