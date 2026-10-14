import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

@Model
final class StoredNativeRestoreStaging {
    @Attribute(.unique) var operationKey: String
    var binding: Data
    init(operationID: UUID, binding: Data) { operationKey = operationID.uuidString; self.binding = binding }
}

/// Opaque transaction progress. The protected original intent retains the reviewed user inputs.
struct NativeRestoreStagingBinding: Codable, Equatable {
    let format: String
    let operationID: UUID
    let digest: Data
    let registryStoreID: UUID
    let principal: UUID
    let sourceSpaceID: UUID?
    let destinations: [NativeRestoreStagedIdentity]
    init(_ review: NativeReviewedLocalRestore, digest: Data) throws {
        format = "veyrandi-native-restore-staging"
        operationID = review.operationID; self.digest = digest
        registryStoreID = review.registry.basis.storeID; principal = review.registry.basis.principal.rawValue
        sourceSpaceID = review.registry.selectedSpaceID?.rawValue
        destinations = try review.destinations.map { try .init($0.book) }
    }
    func encoded() throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(self)
        guard digest.count == 32, bytes.count <= 64 * 1024 else { throw LedgerPersistenceError.invalidArchive }
        return bytes
    }
}
struct NativeRestoreStagedIdentity: Codable, Equatable {
    let spaceID: UUID
    let storeID: UUID
    let directoryID: UUID
    init(_ book: NativeLocalBook) throws {
        guard case .restored(let identity) = book.location else { throw DomainValidationError.scopeMismatch }
        spaceID = book.spaceID.rawValue; storeID = book.storeID; directoryID = identity
    }
}

extension SwiftDataLocalDataRegistry {
    func reserveStaging(
        _ review: NativeReviewedLocalRestore, digest: Data, context: ModelContext
    ) throws -> StoredNativeRestoreStaging {
        let binding = try NativeRestoreStagingBinding(review, digest: digest).encoded()
        let records = try context.fetch(FetchDescriptor<StoredNativeRestoreStaging>())
        if let existing = records.first(where: { $0.operationKey == review.operationID.uuidString }) {
            guard existing.binding == binding else { throw DomainValidationError.conflict }
            return existing
        }
        guard
            review.destinations.allSatisfy({
                !FileManager.default.fileExists(atPath: $0.book.directoryURL(in: root).path)
            })
        else { throw DomainValidationError.conflict }
        let record = StoredNativeRestoreStaging(operationID: review.operationID, binding: binding)
        context.insert(record)
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
        return record
    }
}
