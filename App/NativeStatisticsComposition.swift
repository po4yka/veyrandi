import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiUI

/// The statistics offices reader. An isolated test store never reaches an office: it reads fixed tables instead.
@MainActor
enum NativeStatisticsComposition {
    /// The loaded session. A source that is on is read at most once a day; nothing is sent while none is on.
    static func session(_ store: any NativeStatisticsStore) async -> NativeStatisticsSession {
        let session = NativeStatisticsSession(store: store, reader: reader())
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
        return try? NativeStatisticsOffices.live()
    }
}

#if DEBUG
    /// Fixed published tables; no request leaves the device.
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
                case .rosstat: throw NativeStatisticsError.noChannel
                }
            return try .init(
                source: source, geography: geography, year: 2025, values: values, release: "test", retrievedAt: Date())
        }
    }
#endif
