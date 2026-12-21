import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiUI

@MainActor
enum NativeStatisticsComposition {
    static func session(_ store: any NativeStatisticsStore) async -> NativeStatisticsSession {
        let session = NativeStatisticsSession(store: store, reader: reader(), now: Date.init)
        await session.load()
        Task { await session.refreshIfOld() }
        return session
    }

    static func reader(_ arguments: [String] = ProcessInfo.processInfo.arguments)
        -> (any NativeStatisticalSourceReader)?
    {
        #if DEBUG
            if arguments.contains("-native-test-store") { return NativeStatisticsTestReader() }
        #endif
        do {
            return try NativeStatisticsOffices.live(now: Date.init)
        } catch {
            NativeFailureLog.record("statistics offices", error)
            return nil
        }
    }
}

#if DEBUG
    private struct NativeStatisticsTestReader: NativeStatisticalSourceReader {
        func latest(_ source: NativeStatisticalSource, geography: String) throws -> NativeStatisticalTable {
            let values: NativeStatisticalTable.Values =
                switch source {
                case .eurostat:
                    .deciles(
                        try ["14556", "18789", "22240", "25499", "28891", "32676", "37343", "43525", "54971"].map {
                            try ExactDecimal($0)
                        })
                case .geostat: .monthlyAverage(try ExactDecimal("630.7"))
                case .worldBank: .monthlyAverage(try ExactDecimal("38784.32"))
                }
            return try .init(
                source: source, geography: geography, year: 2025, values: values, release: "test", retrievedAt: Date())
        }
    }
#endif
