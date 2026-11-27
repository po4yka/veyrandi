public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredNativeLocalRegistry {
    @Attribute(.unique) var key: String
    var contents: Data
    init(contents: Data) { key = "registry"; self.contents = contents }
}

public actor SwiftDataLocalDataRegistry: NativeLocalDataRegistry {
    let root: URL
    let initialURL: URL
    let initialSpace: SpaceID
    let owner: LocalIdentity
    let registryURL: URL
    let storageAllowsSave: Bool
    let container: ModelContainer
    let observer: (@Sendable (LedgerCommitStage) throws -> Void)?
    let cleanupObserver: (@Sendable (URL) throws -> Void)?

    public init(
        rootURL: URL, currentLedgerURL: URL, currentSpaceID: SpaceID, owner: LocalIdentity,
        storageAllowsSave: Bool = true, commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil,
        cleanupObserver: (@Sendable (URL) throws -> Void)? = nil
    ) throws {
        let root = rootURL.standardizedFileURL.resolvingSymlinksInPath()
        let current = currentLedgerURL.standardizedFileURL.resolvingSymlinksInPath()
        guard current.deletingLastPathComponent() == root, current.lastPathComponent != "local-registry.sqlite" else {
            throw DomainValidationError.scopeMismatch
        }
        self.root = root; initialURL = current; initialSpace = currentSpaceID; self.owner = owner
        registryURL = root.appending(path: "local-registry.sqlite"); observer = commitObserver
        self.cleanupObserver = cleanupObserver
        self.storageAllowsSave = storageAllowsSave
        if !storageAllowsSave {
            do {
                _ = try registryURL.resourceValues(forKeys: [.isRegularFileKey])
            } catch CocoaError.fileReadNoSuchFile {
                throw LedgerPersistenceError.readOnly
            }
        }
        let schema = Schema([StoredNativeLocalRegistry.self, StoredNativeRestoreStaging.self])
        let configuration = ModelConfiguration(
            "NativeLocalRegistry", schema: schema, url: registryURL, allowsSave: storageAllowsSave,
            cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
        if storageAllowsSave { try NativeBookDirectory.protectSQLite(at: registryURL) }
        try Self.retireDeletedBooks(in: container, root: root, registryURL: registryURL)
    }
    public func read() async throws -> NativeLocalRegistryRead {
        try LedgerStoreGate.withOrderedStores([initialURL, registryURL]) {
            let context = makeContext()
            if let stored = try load(context) { return stored.value.read }
            guard storageAllowsSave else { throw LedgerPersistenceError.readOnly }
            let source = try initialRead()
            let descriptor = try NativeLocalBook(
                spaceID: initialSpace, storeID: source.basis.storeID, name: owner.displayName,
                location: .current(ledgerFilename: initialURL.lastPathComponent))
            let value = NativeLocalRegistryContents(
                read: try .init(
                    basis: .init(storeID: UUID(), principal: owner.id, revision: .initial),
                    books: [descriptor], selectedSpaceID: initialSpace), receipts: [], selections: [],
                retiredRestores: [], deletions: [], creations: [], retiredCreations: [])
            context.insert(StoredNativeLocalRegistry(contents: try encode(value)))
            try Task.checkCancellation(); try context.save()
            return value.read
        }
    }
    private func initialRead() throws -> FinancialEngineRead {
        try LedgerStoreGate.forStore(initialURL).requireActive(spaceID: initialSpace)
        if FileManager.default.fileExists(atPath: initialURL.path) {
            return try NativeLocalDataDisk.read(url: initialURL, spaceID: initialSpace, owner: owner)
        }
        guard
            !["-wal", "-shm"].contains(where: {
                FileManager.default.fileExists(atPath: initialURL.path + $0)
            })
        else { throw LedgerPersistenceError.invalidArchive }
        let descriptor = try NativeLocalBook(
            spaceID: initialSpace, storeID: UUID(), name: owner.displayName,
            location: .current(ledgerFilename: initialURL.lastPathComponent))
        return try NativeLocalDataDisk.install(
            book: LedgerBook(spaceID: initialSpace), descriptor: descriptor, root: root, owner: owner)
    }

    public func restore(
        _ review: NativeReviewedLocalRestore, at instant: Date
    ) async throws -> NativeLocalRestoreAcceptance {
        switch review.authority {
        case .selectedBook(let basis):
            guard let source = review.registry.books.first(where: { $0.spaceID == basis.spaceID }) else {
                throw DomainValidationError.scopeMismatch
            }
            let sourceURL = source.ledgerURL(in: root)
            return try LedgerStoreGate.withOrderedStores([sourceURL, registryURL, restoreIntentsURL]) {
                try accept(review, sourceURL: sourceURL, at: instant)
            }
        case .emptyRegistry:
            return try LedgerStoreGate.withOrderedStores([registryURL, restoreIntentsURL]) {
                try accept(review, sourceURL: nil, at: instant)
            }
        }
    }
    public func lookup(operationID: UUID) async throws -> NativeLocalRestoreLookup? {
        try LedgerStoreGate.forStore(registryURL).criticalSection.withLock { _ in
            guard let value = try load(makeContext())?.value else { return nil }
            if let retired = value.retiredRestores.first(where: { $0.operationID == operationID }) {
                return .deleted(retired)
            }
            return value.receipts.first { $0.operationID == operationID }.map(NativeLocalRestoreLookup.accepted)
        }
    }

    func makeContext() -> ModelContext {
        let context = ModelContext(container); context.autosaveEnabled = false; return context
    }

    func load(_ context: ModelContext) throws -> (
        record: StoredNativeLocalRegistry, value: NativeLocalRegistryContents
    )? {
        let records = try context.fetch(FetchDescriptor<StoredNativeLocalRegistry>())
        guard records.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let record = records.first else { return nil }
        let wire = try JSONDecoder().decode(NativeLocalRegistryWire.self, from: record.contents)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        guard try NativeStoredJSON.matches(record.contents, encoded: encoder.encode(wire)) else {
            throw LedgerPersistenceError.invalidArchive
        }
        let value = try wire.value()
        guard value.read.basis.principal == owner.id else { throw DomainValidationError.scopeMismatch }
        return (record, value)
    }

    func encode(_ value: NativeLocalRegistryContents) throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(NativeLocalRegistryWire(value))
    }
}
