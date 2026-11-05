import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

struct NativeDeliveryContextWire: Codable {
    let artifactID: UUID
    let registryStoreID: UUID
    let principalID: UUID
    let registryRevision: UInt64
    let revision: UInt64
    let sourceSpaceIDs: [UUID]
    init(_ value: NativeDataOperationalContext) {
        artifactID = value.artifactID; registryStoreID = value.registry.storeID
        principalID = value.registry.principal.rawValue; registryRevision = value.registry.revision.rawValue
        revision = value.revision.rawValue; sourceSpaceIDs = value.sourceSpaceIDs.map(\.rawValue)
    }
    func value() throws -> NativeDataOperationalContext {
        try .init(
            artifactID: artifactID,
            registry: .init(storeID: registryStoreID, principal: .init(principalID), revision: .init(registryRevision)),
            revision: .init(revision), sourceSpaceIDs: sourceSpaceIDs.map(SpaceID.init))
    }
}
struct NativeDeliveryProtectedRow: Hashable, Sendable {
    let context: NativeDataOperationalContext
    let sealed: Data?
}

enum NativeDeferredDeliveryDisk {
    static func context(root: URL, allowsSave: Bool) throws -> ModelContext {
        let schema = Schema([StoredNativeDeferredDelivery.self])
        let config = ModelConfiguration(
            "NativeDeferredDelivery", schema: schema,
            url: root.appending(path: "delivery-jobs.sqlite"), allowsSave: allowsSave, cloudKitDatabase: .none)
        let context = ModelContext(try ModelContainer(for: schema, configurations: [config]))
        context.autosaveEnabled = false; return context
    }
    static func registry(root: URL) throws -> NativeLocalRegistryRead { try registryContents(root: root).read }
    static func registryContents(root: URL) throws -> NativeLocalRegistryContents {
        let url = root.appending(path: "local-registry.sqlite")
        guard FileManager.default.fileExists(atPath: url.path) else { throw LedgerPersistenceError.invalidArchive }
        let schema = Schema([StoredNativeLocalRegistry.self, StoredNativeRestoreStaging.self])
        let config = ModelConfiguration(
            "NativeLocalRegistry", schema: schema, url: url, allowsSave: false, cloudKitDatabase: .none)
        let context = ModelContext(try ModelContainer(for: schema, configurations: [config]))
        let rows = try context.fetch(FetchDescriptor<StoredNativeLocalRegistry>())
        guard rows.count == 1, let row = rows.first, row.key == "registry" else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try JSONDecoder().decode(NativeLocalRegistryWire.self, from: row.contents).value()
    }
    static func rows(_ context: ModelContext) throws -> [StoredNativeDeferredDelivery] {
        let rows = try context.fetch(FetchDescriptor<StoredNativeDeferredDelivery>())
        guard Set(rows.map(\.artifactKey)).count == rows.count else { throw LedgerPersistenceError.invalidArchive }
        return rows
    }
    static func value(_ row: StoredNativeDeferredDelivery) throws -> NativeDeliveryProtectedRow {
        guard row.contextBytes.count <= 128 * 1024, row.payloadDigest.count == 32,
            !row.keyCleanupPending || (row.sealedBytes == nil && row.retirementOperationID != nil)
        else { throw LedgerPersistenceError.invalidArchive }
        let wire = try JSONDecoder().decode(NativeDeliveryContextWire.self, from: row.contextBytes)
        let context = try wire.value()
        guard try encode(NativeDeliveryContextWire(context)) == row.contextBytes,
            row.artifactKey == context.artifactID.uuidString,
            row.sealedBytes.map({ $0.count <= NativeBackupLimits.retainedBytes + 29 }) ?? true
        else { throw LedgerPersistenceError.invalidArchive }
        return .init(context: context, sealed: row.sealedBytes)
    }
    static func encode<Value: Encodable>(_ value: Value) throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]; return try encoder.encode(value)
    }
    static func requireIdentity(_ expected: NativeLocalRegistryBasis, current: NativeLocalRegistryRead) throws {
        guard current.basis.storeID == expected.storeID, current.basis.principal == expected.principal,
            expected.revision <= current.basis.revision
        else { throw DomainValidationError.conflict }
    }
    static func requireSources(
        _ value: NativeDeferredDataDelivery, current: NativeLocalRegistryRead, root: URL, owner: LocalIdentity
    ) throws {
        try requireIdentity(value.registry, current: current)
        for snapshot in value.prepared.archive.books {
            let original = snapshot.source.basis
            guard let book = current.books.first(where: { $0.spaceID == original.spaceID }),
                book.storeID == original.storeID,
                owner.id == original.principal
            else { throw DomainValidationError.scopeMismatch }
            let url = book.ledgerURL(in: root)
            guard FileManager.default.fileExists(atPath: url.path) else { throw LedgerPersistenceError.invalidArchive }
            try LedgerStoreGate.forStore(url).requireActive(spaceID: book.spaceID)
            let source = try NativeLocalDataDisk.read(url: url, spaceID: book.spaceID, owner: owner)
            guard source.basis.storeID == original.storeID, source.basis.principal == original.principal,
                source.basis.accessRevision == original.accessRevision,
                source.basis.storeGeneration >= original.storeGeneration
            else { throw DomainValidationError.conflict }
        }
    }
}
