import Foundation
import VeyrandiApplication
import VeyrandiCore

extension NativeLocalBook {
    var restoredDirectoryID: UUID? {
        if case .restored(let identity) = location { return identity }
        return nil
    }

    func ownedFiles(in root: URL) -> [URL] {
        NativeLocalBookStore.allCases.flatMap { NativeLocalBookStore.files(of: storeURL($0, in: root)) }
            + [
                directoryURL(in: root).appending(path: NativeLocalBookStore.importedSourcesFilename),
                NativeRelatedSyncDisk.directory(directoryURL(in: root), space: spaceID),
                NativeRelatedSyncDisk.personalOwnerFile(directoryURL(in: root), space: spaceID),
            ]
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
            guard directory.resolvingSymlinksInPath().path == directory.standardizedFileURL.path else {
                throw DomainValidationError.scopeMismatch
            }
            try observer?(directory)
            if FileManager.default.fileExists(atPath: directory.path) {
                try FileManager.default.removeItem(at: directory)
            }
        case .current:
            for url in book.ownedFiles(in: root) {
                guard url.deletingLastPathComponent() == root,
                    url.resolvingSymlinksInPath().path == url.standardizedFileURL.path
                else { throw DomainValidationError.scopeMismatch }
                try observer?(url)
                if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
            }
        }
        try LedgerTransferDecision.retire(book.spaceID, in: root)
    }
}
