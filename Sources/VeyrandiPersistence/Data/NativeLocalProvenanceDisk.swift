public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

private struct NativeLocalProvenanceWire: Codable {
    let format: String
    let spaceID: UUID
    let storeID: UUID
    let sources: NativePackedOrigins
}

enum NativeLocalProvenanceDisk {
    static func install(_ sources: [NativeDataOriginalSource], book: NativeLocalBook, root: URL) throws {
        let url = book.directoryURL(in: root).appending(path: NativeLocalBookStore.importedSourcesFilename)
        guard !FileManager.default.fileExists(atPath: url.path) else { throw DomainValidationError.conflict }
        try write(sources, book: book, url: url)
    }

    private static func write(_ sources: [NativeDataOriginalSource], book: NativeLocalBook, url: URL) throws {
        let value = NativeLocalProvenanceWire(
            format: "veyrandi-native-imported-sources", spaceID: book.spaceID.rawValue,
            storeID: book.storeID, sources: try NativePackedOrigins(sources))
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(value)
        guard bytes.count <= NativeBackupLimits.retainedBytes else { throw LedgerPersistenceError.invalidArchive }
        try bytes.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
    static func prune(
        book: NativeLocalBook, root: URL, removed: Set<EntityID<LedgerEvent>>, siblings: [NativeLocalBook]
    ) throws
        -> [NativeDataOriginalSource]
    {
        let originals = try read(book: book, root: root)
        guard !removed.isEmpty, !originals.isEmpty else { return originals }
        let clean = try originals.map { try $0.excludingDestinationEvents(removed) }
        if clean != originals {
            try write(
                clean, book: book,
                url: book.directoryURL(in: root).appending(path: NativeLocalBookStore.importedSourcesFilename))
        }
        var historical: [SpaceID: Set<EntityID<LedgerEvent>>] = [:]
        for origin in clean {
            historical[origin.source.basis.spaceID, default: []].formUnion(
                origin.source.ledger.execution.purgedEventIDs)
        }
        for sibling in siblings where sibling.spaceID != book.spaceID {
            let prior = try read(book: sibling, root: root)
            let updated = try prior.map { try $0.excludingHistoricalDeliveryEvents(historical) }
            if updated != prior {
                try write(
                    updated, book: sibling,
                    url: sibling.directoryURL(in: root).appending(path: NativeLocalBookStore.importedSourcesFilename))
            }
        }
        return clean
    }
    static func read(book: NativeLocalBook, root: URL) throws -> [NativeDataOriginalSource] {
        if case .current = book.location { return [] }
        let url = book.directoryURL(in: root).appending(path: NativeLocalBookStore.importedSourcesFilename)
        let bytes = try Data(contentsOf: url)
        guard bytes.count <= NativeBackupLimits.retainedBytes else { throw LedgerPersistenceError.invalidArchive }
        let value = try JSONDecoder().decode(NativeLocalProvenanceWire.self, from: bytes)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        guard value.format == "veyrandi-native-imported-sources", value.spaceID == book.spaceID.rawValue,
            value.storeID == book.storeID, try NativeStoredJSON.matches(bytes, encoded: encoder.encode(value))
        else { throw LedgerPersistenceError.invalidArchive }
        let sources = try value.sources.sources()
        guard Set(sources.map(\.archiveID)).count == sources.count else {
            throw DomainValidationError.duplicateIdentity
        }
        return sources
    }
}

extension SwiftDataLocalDataRegistry {
    public func importedSources(spaceID: SpaceID) async throws -> [NativeDataOriginalSource] {
        let first = try await read()
        guard let book = first.books.first(where: { $0.spaceID == spaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        if case .current = book.location { return [] }
        return try LedgerStoreGate.withOrderedStores([registryURL, book.ledgerURL(in: root)]) {
            guard let registry = try load(makeContext())?.value, registry.read == first else {
                throw DomainValidationError.conflict
            }
            let restore = registry.receipts.first { $0.destinations.contains { $0.book.spaceID == spaceID } }
            let siblings = restore?.destinations.map(\.book).filter { first.books.contains($0) } ?? []
            let source = try NativeLocalDataDisk.read(url: book.ledgerURL(in: root), spaceID: spaceID, owner: owner)
            guard source.basis.storeID == book.storeID else { throw DomainValidationError.conflict }
            return try NativeLocalProvenanceDisk.prune(
                book: book, root: root, removed: source.ledger.execution.purgedEventIDs, siblings: siblings)
        }
    }
}
