public import Foundation
import VeyrandiApplication
public import VeyrandiCore

public enum NativeAgentRates {
    public static func stored(at url: URL) async -> [ExchangeRateBasis] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        do {
            return try await SwiftDataCurrencyStore(storeURL: url, storageAllowsSave: false).read().activeRates
        } catch {
            NativeFailureLog.record("agent exchange rates", error)
            return []
        }
    }
}
