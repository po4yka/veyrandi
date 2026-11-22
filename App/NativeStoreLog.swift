import Foundation
import OSLog

/// Records why opening a book or leaving the example failed. The stage, domain, and code are public; the
/// description can contain store paths or values, so it stays private.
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

    /// Runs one store step. A failure logs the step name, for example a store file name, and throws the same error,
    /// so callers keep their error handling. The name must not contain paths or user values.
    static func step<T>(_ name: String, _ body: () async throws -> T) async throws -> T {
        do { return try await body() } catch {
            if !(error is CancellationError) { failure("store \(name)", error) }
            throw error
        }
    }
}
