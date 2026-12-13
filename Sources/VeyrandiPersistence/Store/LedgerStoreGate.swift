import Darwin
import Foundation
import Synchronization
import VeyrandiApplication
import VeyrandiCore

final class LedgerStoreGate: Sendable {
    private static let registry = Mutex<[URL: LedgerStoreGate]>([:])
    private let criticalSection: StoreCriticalSection

    private let registryRoot: URL
    private let bookDirectoryID: UUID?

    private init(url: URL) {
        criticalSection = StoreCriticalSection(url: url)
        let directory = url.deletingLastPathComponent()
        let parent = directory.deletingLastPathComponent()
        bookDirectoryID = parent.lastPathComponent == "books" ? UUID(uuidString: directory.lastPathComponent) : nil
        registryRoot = bookDirectoryID == nil ? directory : parent.deletingLastPathComponent()
    }
    private let retiredSpaces = Mutex<Set<SpaceID>>([])

    func withLock<Value>(_ body: () throws -> Value) throws -> Value {
        try criticalSection.withLock(body)
    }

    func retire(spaceID: SpaceID) {
        retiredSpaces.withLock { _ = $0.insert(spaceID) }
    }

    func requireActive(spaceID: SpaceID) throws {
        let retired = DomainValidationError.invalidState("retired local book")
        if retiredSpaces.withLock({ $0.contains(spaceID) }) { throw retired }
        var status = stat()
        guard lstat(Self.deletionNotice(spaceID, in: registryRoot).path, &status) == 0 else {
            let code = errno
            if code == ENOENT { return }
            throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
        }
        let registry = try NativeLocalRegistryDisk.contents(root: registryRoot)
        if registry.deletions.contains(where: {
            $0.receipt.deletedSpaceID == spaceID && $0.receipt.deletedDirectoryID == bookDirectoryID
        }) {
            retire(spaceID: spaceID)
            throw retired
        }
    }

    static func announceDeletion(_ space: SpaceID, in root: URL) throws {
        try Data().write(
            to: deletionNotice(space, in: root),
            options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private static func deletionNotice(_ space: SpaceID, in root: URL) -> URL {
        root.appending(path: "retired-book-" + space.rawValue.uuidString)
    }

    static func withOrderedStores<Result: Sendable>(_ sourceURLs: [URL], body: () throws -> Result) throws -> Result {
        let urls = Set(sourceURLs.map(canonicalURL)).sorted { $0.path < $1.path }
        func locked(_ index: Int) throws -> Result {
            guard index < urls.count else { return try body() }
            return try forStore(urls[index]).withLock { try locked(index + 1) }
        }
        return try locked(0)
    }

    private static func canonicalURL(_ url: URL) -> URL {
        URL(filePath: url.standardizedFileURL.resolvingSymlinksInPath().path, directoryHint: .notDirectory)
    }

    static func forStore(_ url: URL) -> LedgerStoreGate {
        let key = canonicalURL(url)
        return registry.withLock { values in
            if let existing = values[key] { return existing }
            let created = LedgerStoreGate(url: key)
            values[key] = created
            return created
        }
    }
}

private final class StoreCriticalSection: Sendable {
    let url: URL
    private let mutex = NSLock()

    init(url: URL) { self.url = url }

    func withLock<Value>(_ body: () throws -> Value) throws -> Value {
        try mutex.withLock { try coordinate(body) }
    }

    private func coordinate<Value>(_ body: () throws -> Value) throws -> Value {
        var failure: NSError?
        var result: Result<Value, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &failure) { _ in
            result = Result { try body() }
        }
        if let failure { throw failure }
        guard let result else { throw LedgerPersistenceError.invalidArchive }
        return try result.get()
    }
}
