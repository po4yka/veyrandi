import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

@Model
final class StoredNativeRestoreIntent {
    @Attribute(.unique) var operationKey: String
    var registryStoreID: UUID
    var principalID: UUID
    var canonicalDigest: Data
    var protectedInput: Data?
    init(_ intent: NativeProtectedLocalRestore, bytes: Data) {
        operationKey = intent.identity.operationID.uuidString; registryStoreID = intent.registryBasis.storeID
        principalID = intent.registryBasis.principal.rawValue; canonicalDigest = intent.canonicalDigest
        protectedInput = bytes
    }
    init(cancelling review: NativeReviewedLocalRestore, digest: Data) {
        operationKey = review.operationID.uuidString; registryStoreID = review.registry.basis.storeID
        principalID = review.registry.basis.principal.rawValue; canonicalDigest = digest
        protectedInput = nil
    }

}

enum NativeRestoreIntentDisk {
    static func context(url: URL, allowsSave: Bool) throws -> ModelContext {
        let schema = Schema([StoredNativeRestoreIntent.self])
        let configuration = ModelConfiguration(
            "NativeRestoreIntents", schema: schema, url: url, allowsSave: allowsSave, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(container); context.autosaveEnabled = false; return context
    }
    static func records(
        _ context: ModelContext, basis: NativeLocalRegistryBasis
    ) throws -> [StoredNativeRestoreIntent] {
        let records = try context.fetch(FetchDescriptor<StoredNativeRestoreIntent>())
        guard Set(records.map(\.operationKey)).count == records.count,
            records.allSatisfy({
                UUID(uuidString: $0.operationKey) != nil && $0.registryStoreID == basis.storeID
                    && $0.principalID == basis.principal.rawValue && $0.canonicalDigest.count == 32
            })
        else { throw LedgerPersistenceError.invalidArchive }
        return records
    }
    static func encode(_ intent: NativeProtectedLocalRestore) throws -> Data {
        try encoder.encode(NativeProtectedRestoreWire(intent))
    }
    static func value(_ record: StoredNativeRestoreIntent) throws -> NativeProtectedLocalRestore? {
        guard let bytes = record.protectedInput else { return nil }
        guard bytes.count <= NativeBackupLimits.retainedBytes else { throw LedgerPersistenceError.invalidArchive }
        let wire = try JSONDecoder().decode(NativeProtectedRestoreWire.self, from: bytes)
        guard try NativeStoredJSON.matches(bytes, encoded: encoder.encode(wire)) else {
            throw LedgerPersistenceError.invalidArchive
        }
        let intent = try wire.value()
        guard intent.identity.operationID.uuidString == record.operationKey,
            intent.registryBasis.storeID == record.registryStoreID,
            intent.registryBasis.principal.rawValue == record.principalID,
            intent.canonicalDigest == record.canonicalDigest
        else { throw LedgerPersistenceError.invalidArchive }
        return intent
    }
    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]; return encoder
    }
}
