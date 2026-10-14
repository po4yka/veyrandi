import Foundation
import Synchronization

/// The host app is the only cross-process writer. Instances in this process share one store critical section.
final class LedgerStoreGate: Sendable {
    private static let registry = Mutex<[URL: LedgerStoreGate]>([:])
    let criticalSection = Mutex(())

    static func forStore(_ url: URL) -> LedgerStoreGate {
        let key = url.standardizedFileURL.resolvingSymlinksInPath()
        return registry.withLock { values in
            if let existing = values[key] { return existing }
            let created = LedgerStoreGate()
            values[key] = created
            return created
        }
    }
}
