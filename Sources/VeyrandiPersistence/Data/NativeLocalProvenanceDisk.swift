public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

private struct NativeLocalProvenanceWire: Codable {
    let format: String
    let spaceID: UUID
    let storeID: UUID
    let sources: [NativeDataWireOrigin]
}

enum NativeLocalProvenanceDisk {
    static func install(_ sources: [NativeDataOriginalSource], book: NativeLocalBook, root: URL) throws {
        let value = NativeLocalProvenanceWire(
            format: "veyrandi-native-imported-sources", spaceID: book.spaceID.rawValue,
            storeID: book.storeID, sources: try sources.map(NativeDataWireOrigin.init))
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(value)
        guard bytes.count <= NativeBackupLimits.retainedBytes else { throw LedgerPersistenceError.invalidArchive }
        let url = book.directoryURL(in: root).appending(path: NativeLocalBookStore.importedSourcesFilename)
        guard !FileManager.default.fileExists(atPath: url.path) else { throw DomainValidationError.conflict }
        try bytes.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
    static func read(book: NativeLocalBook, root: URL) throws -> [NativeDataOriginalSource] {
        if case .current = book.location { return [] }
        let url = book.directoryURL(in: root).appending(path: NativeLocalBookStore.importedSourcesFilename)
        let bytes = try Data(contentsOf: url)
        guard bytes.count <= NativeBackupLimits.retainedBytes else { throw LedgerPersistenceError.invalidArchive }
        let value = try JSONDecoder().decode(NativeLocalProvenanceWire.self, from: bytes)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        guard value.format == "veyrandi-native-imported-sources", value.spaceID == book.spaceID.rawValue,
            value.storeID == book.storeID, try encoder.encode(value) == bytes
        else { throw LedgerPersistenceError.invalidArchive }
        let sources = try value.sources.map { try $0.value() }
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
        return try LedgerStoreGate.withOrderedStores([registryURL, book.ledgerURL(in: root)]) {
            guard try load(makeContext())?.value.read == first else { throw DomainValidationError.conflict }
            let source = try NativeLocalDataDisk.read(url: book.ledgerURL(in: root), spaceID: spaceID, owner: owner)
            guard source.basis.storeID == book.storeID else { throw DomainValidationError.conflict }
            return try NativeLocalProvenanceDisk.read(book: book, root: root)
        }
    }
}
