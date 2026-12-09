import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiUI

@MainActor
enum NativeRateFeedComposition {
    static func session(_ store: any NativeCurrencyStore) async -> NativeCurrencySession {
        let session = NativeCurrencySession(store: store, feeds: reader(), now: Date.init)
        await session.load()
        if let today = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current) {
            Task { await session.refreshIfOld(today: today) }
        }
        return session
    }

    static func reader(_ arguments: [String] = ProcessInfo.processInfo.arguments) -> (any NativeRateFeedReader)? {
        #if DEBUG
            if arguments.contains("-native-test-store") { return NativeRateFeedTestReader() }
        #endif
        do {
            return try NativeCentralBankRates.live(now: Date.init)
        } catch {
            NativeFailureLog.record("central bank rates", error)
            return nil
        }
    }
}

#if DEBUG
    private struct NativeRateFeedTestReader: NativeRateFeedReader {
        func latest(_ feed: NativeRateFeed, asOf day: FinancialDate) throws -> [ExchangeRateBasis] {
            let rows: [(String, String)] =
                switch feed {
                case .nbg: [("USD", "2.7"), ("EUR", "2.95")]
                case .ecb: [("USD", "1.1"), ("GEL", "3.05")]
                case .cbr: [("USD", "80"), ("EUR", "88")]
                }
            return try rows.map { code, rate in
                let other = try Currency(code: code)
                let pair =
                    feed == .ecb
                    ? CurrencyPair(source: feed.currency, destination: other)
                    : CurrencyPair(source: other, destination: feed.currency)
                return try ExchangeRateBasis(
                    pair: pair, rate: ExactDecimal(rate),
                    provenance: .init(source: feed.provenance, date: day, observedAt: Date()))
            }
        }
    }
#endif
