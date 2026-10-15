import Foundation
import VeyrandiApplication
import VeyrandiCore

extension NativeLocalBook {
    var restoredDirectoryID: UUID? {
        if case .restored(let identity) = location { return identity }
        return nil
    }

    func ownedFiles(in root: URL) -> [URL] {
        let directory = directoryURL(in: root)
        let stores =
            [ledgerURL(in: root)]
            + [
                "basis-entry-drafts.sqlite", "analysis-history.sqlite", "ledger-reviews.sqlite",
                "planning-drafts.sqlite", "discarded-intents.sqlite", "connections.sqlite", "overview.sqlite",
            ].map { directory.appending(path: $0) }
        return stores.flatMap { url in
            [url, URL(fileURLWithPath: url.path + "-wal"), URL(fileURLWithPath: url.path + "-shm")]
        }
            + [directory.appending(path: "imported-sources.json")]
    }
}

enum NativeLocalBookDiskCleanup {
    static func remove(_ book: NativeLocalBook, root: URL, observer: (@Sendable (URL) throws -> Void)?) throws {
        switch book.location {
        case .restored:
            let directory = book.directoryURL(in: root)
            guard directory.deletingLastPathComponent().standardizedFileURL.path == root.appending(path: "books").path
            else {
                throw DomainValidationError.scopeMismatch
            }
            // Only the registry's exclusively allocated namespace may be removed as a directory.
            guard directory.resolvingSymlinksInPath() == directory.standardizedFileURL else {
                throw DomainValidationError.scopeMismatch
            }
            try observer?(directory)
            if FileManager.default.fileExists(atPath: directory.path) {
                try FileManager.default.removeItem(at: directory)
            }
        case .current:
            for url in book.ownedFiles(in: root) {
                guard url.deletingLastPathComponent() == root,
                    url.resolvingSymlinksInPath() == url.standardizedFileURL
                else { throw DomainValidationError.scopeMismatch }
                try observer?(url)
                if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
            }
        }
    }
}
