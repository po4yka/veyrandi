import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Official rate feeds")
struct NativeRateFeedTests {
    @Test("Each feed names its own bank, currency, host, and provenance")
    func feedIdentity() {
        #expect(NativeRateFeed.allCases.count == 3)
        #expect(NativeRateFeed.nbg.currency == .gel && NativeRateFeed.nbg.host == "nbg.gov.ge")
        #expect(NativeRateFeed.ecb.currency == .eur && NativeRateFeed.ecb.host == "www.ecb.europa.eu")
        #expect(NativeRateFeed.cbr.currency == .rub && NativeRateFeed.cbr.host == "www.cbr.ru")
        #expect(NativeRateFeed.nbg.provenance == "National Bank of Georgia")
        #expect(NativeRateFeed.ecb.provenance == "European Central Bank")
        #expect(NativeRateFeed.cbr.provenance == "Bank of Russia")
        #expect(Set(NativeRateFeed.allCases.map(\.provenance)).count == 3)
        #expect(NativeRateFeed.allCases.allSatisfy { $0.provenance != "Manual" })
        #expect(NativeRateFeed.nbg.source == .nbg)
        #expect(NativeRateFeed.ecb.source == .ecb)
        #expect(NativeRateFeed.cbr.source == .cbr)
    }

    @Test("Only the ECB feed has an attribution page")
    func attribution() {
        #expect(NativeRateFeed.ecb.attributionURL?.host == "www.ecb.europa.eu")
        #expect(NativeRateFeed.nbg.attributionURL == nil)
        #expect(NativeRateFeed.cbr.attributionURL == nil)
    }

    @Test("A rate belongs to a feed only with its provenance, no manual flag, and the feed currency on one side")
    func feedRateMatching() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 4)
        func rate(_ source: String, manual: Bool, _ from: Currency, _ into: Currency) throws -> ExchangeRateBasis {
            try ExchangeRateBasis(
                pair: .init(source: from, destination: into), rate: ExactDecimal("1.1"),
                provenance: .init(source: source, date: day, manualOverride: manual))
        }
        let ecb = "European Central Bank"
        let genuine = try rate(ecb, manual: false, .eur, .usd)
        #expect(NativeCurrencyPreferences.isFeedRate(genuine, of: .ecb))
        #expect(NativeCurrencyPreferences.isFeedRate(try rate(ecb, manual: false, .usd, .eur), of: .ecb))
        #expect(!NativeCurrencyPreferences.isFeedRate(genuine, of: .nbg))
        #expect(!NativeCurrencyPreferences.isFeedRate(try rate(ecb, manual: true, .eur, .usd), of: .ecb))
        #expect(!NativeCurrencyPreferences.isFeedRate(try rate(ecb, manual: false, .usd, .gel), of: .ecb))
    }
}
