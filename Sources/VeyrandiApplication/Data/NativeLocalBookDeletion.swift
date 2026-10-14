public import Foundation
public import VeyrandiCore

/// Retirement fixes the selected local scope and its reviewed replacement. It conveys no remote authority.
public struct NativeReviewedLocalBookDeletion: Hashable, Sendable {
    public let operationID: UUID
    public let registry: NativeLocalRegistryRead
    public let source: CalculationReadBasis
    public let replacement: CalculationReadBasis?

    public init(
        operationID: UUID = UUID(), registry: NativeLocalRegistryRead,
        source: CalculationReadBasis, replacement: CalculationReadBasis?
    ) throws {
        guard registry.selectedSpaceID == source.spaceID,
            source.principal == registry.basis.principal,
            registry.books.contains(where: { $0.spaceID == source.spaceID && $0.storeID == source.storeID })
        else { throw DomainValidationError.scopeMismatch }
        let remaining = registry.books.filter { $0.spaceID != source.spaceID }
        if let replacement {
            guard replacement.principal == registry.basis.principal,
                remaining.contains(where: { $0.spaceID == replacement.spaceID && $0.storeID == replacement.storeID })
            else { throw DomainValidationError.scopeMismatch }
        } else if !remaining.isEmpty {
            throw DomainValidationError.scopeMismatch
        }
        self.operationID = operationID; self.registry = registry
        self.source = source; self.replacement = replacement
    }
}

public struct NativeLocalBookDeletionReceipt: Hashable, Sendable {
    public let operationID: UUID
    public let canonicalDigest: Data
    public let deletedSpaceID: SpaceID
    public let deletedStoreID: UUID
    public let deletedDirectoryID: UUID?
    public let replacementSpaceID: SpaceID?
    public let acceptedAt: Date

    public init(
        operationID: UUID, canonicalDigest: Data, deletedSpaceID: SpaceID,
        deletedStoreID: UUID, deletedDirectoryID: UUID?,
        replacementSpaceID: SpaceID?, acceptedAt: Date
    ) throws {
        guard canonicalDigest.count == 32, acceptedAt.timeIntervalSinceReferenceDate.isFinite,
            replacementSpaceID != deletedSpaceID
        else { throw DomainValidationError.invalidValue("local deletion receipt") }
        self.operationID = operationID; self.canonicalDigest = canonicalDigest
        self.deletedSpaceID = deletedSpaceID; self.replacementSpaceID = replacementSpaceID
        self.deletedStoreID = deletedStoreID; self.deletedDirectoryID = deletedDirectoryID
        self.acceptedAt = acceptedAt
    }
}

public enum NativeLocalBookCleanup: Hashable, Sendable { case complete, deferred }

public struct NativeLocalBookDeletionAcceptance: Hashable, Sendable {
    public let receipt: NativeLocalBookDeletionReceipt
    public let registry: NativeLocalRegistryRead
    public let cleanup: NativeLocalBookCleanup
    public init(
        receipt: NativeLocalBookDeletionReceipt, registry: NativeLocalRegistryRead, cleanup: NativeLocalBookCleanup
    ) {
        self.receipt = receipt; self.registry = registry; self.cleanup = cleanup
    }
}
