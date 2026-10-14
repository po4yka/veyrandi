import Foundation
import Synchronization
import VeyrandiCore

/// The host app is the only cross-process writer. Instances in this process share one store critical section.
final class LedgerStoreGate: Sendable {
    private static let registry = Mutex<[URL: LedgerStoreGate]>([:])
    let criticalSection = Mutex(())
    private let retiredSpaces = Mutex<Set<SpaceID>>([])

    func retire(spaceID: SpaceID) {
        retiredSpaces.withLock { _ = $0.insert(spaceID) }
    }

    func requireActive(spaceID: SpaceID) throws {
        guard !retiredSpaces.withLock({ $0.contains(spaceID) }) else {
            throw DomainValidationError.invalidState("retired local book")
        }
    }

    static func withOrderedStores<Result: Sendable>(_ sourceURLs: [URL], body: () throws -> Result) rethrows -> Result {
        let urls = Set(sourceURLs.map { $0.standardizedFileURL.resolvingSymlinksInPath() }).sorted { $0.path < $1.path }
        func locked(_ index: Int) throws -> Result {
            guard index < urls.count else { return try body() }
            return try forStore(urls[index]).criticalSection.withLock { _ in try locked(index + 1) }
        }
        return try locked(0)
    }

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
