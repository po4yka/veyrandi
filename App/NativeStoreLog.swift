import Foundation
import OSLog

enum NativeStoreLog {
    private static let logger = Logger(subsystem: "dev.po4yka.veyrandi", category: "store")

    static func failure(_ stage: String, _ error: any Error) {
        let bridged = error as NSError
        logger.error(
            """
            \(stage, privacy: .public) failed: \(bridged.domain, privacy: .public) \(bridged.code, privacy: .public) \
            \(String(reflecting: error), privacy: .private)
            """)
    }

    static func step<T>(_ name: String, _ body: () async throws -> T) async throws -> T {
        do { return try await body() } catch {
            if !(error is CancellationError) { failure("store \(name)", error) }
            throw error
        }
    }
}
