import Foundation
import Synchronization
import VeyrandiCore

final class LedgerStoreGate: Sendable {
    private static let registry = Mutex<[URL: LedgerStoreGate]>([:])
    let criticalSection: StoreCriticalSection

    private init(url: URL) {
        criticalSection = StoreCriticalSection(url: url)
    }
    private let retiredSpaces = Mutex<Set<SpaceID>>([])

    func retire(spaceID: SpaceID) {
        retiredSpaces.withLock { _ = $0.insert(spaceID) }
    }

    func requireActive(spaceID: SpaceID) throws {
        guard !retiredSpaces.withLock({ $0.contains(spaceID) }) else {
            throw DomainValidationError.invalidState("retired local book")
        }
    }

    static func withOrderedStores<Result: Sendable>(_ sourceURLs: [URL], body: () throws -> Result) throws -> Result {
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
            let created = LedgerStoreGate(url: key)
            values[key] = created
            return created
        }
    }
}

final class StoreCriticalSection: Sendable {
    let url: URL
    private let mutex = Mutex(())

    init(url: URL) { self.url = url }

    func withLock<Value>(_ body: (()) throws -> Value) throws -> Value {
        try mutex.withLock { _ in try coordinate(body) }
    }

    private func coordinate<Value>(_ body: (()) throws -> Value) throws -> Value {
        var failure: NSError?
        var result: Result<Value, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &failure) { _ in
            result = Result { try body(()) }
        }
        if let failure { throw failure }
        guard let result else { throw LedgerPersistenceError.invalidArchive }
        return try result.get()
    }
}
