public import Foundation
public import VeyrandiCore

/// Selection is reviewed against both mounted and destination books. It never grants execution permission.
public struct NativeReviewedLocalBookSelection: Hashable, Sendable {
    public let operationID: UUID
    public let registry: NativeLocalRegistryRead
    public let source: CalculationReadBasis
    public let target: CalculationReadBasis
    public init(
        operationID: UUID = UUID(), registry: NativeLocalRegistryRead,
        source: CalculationReadBasis, target: CalculationReadBasis
    ) throws {
        guard registry.selectedSpaceID == source.spaceID,
            source.principal == registry.basis.principal, target.principal == registry.basis.principal,
            registry.books.contains(where: { $0.spaceID == source.spaceID && $0.storeID == source.storeID }),
            registry.books.contains(where: { $0.spaceID == target.spaceID && $0.storeID == target.storeID })
        else { throw DomainValidationError.scopeMismatch }
        self.operationID = operationID; self.registry = registry; self.source = source; self.target = target
    }
}

public struct NativeLocalBookSelectionReceipt: Hashable, Sendable {
    public let operationID: UUID
    public let canonicalDigest: Data
    public let sourceSpaceID: SpaceID
    public let targetSpaceID: SpaceID
    public let acceptedAt: Date
    public init(
        operationID: UUID, canonicalDigest: Data, sourceSpaceID: SpaceID, targetSpaceID: SpaceID, acceptedAt: Date
    ) throws {
        guard canonicalDigest.count == 32, acceptedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("selection acceptance time")
        }
        self.operationID = operationID; self.canonicalDigest = canonicalDigest
        self.sourceSpaceID = sourceSpaceID; self.targetSpaceID = targetSpaceID; self.acceptedAt = acceptedAt
    }
}

public struct NativeLocalBookSelectionAcceptance: Hashable, Sendable {
    public let receipt: NativeLocalBookSelectionReceipt
    public let registry: NativeLocalRegistryRead
    public init(receipt: NativeLocalBookSelectionReceipt, registry: NativeLocalRegistryRead) {
        self.receipt = receipt; self.registry = registry
    }
}
