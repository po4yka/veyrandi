public import Foundation
public import VeyrandiCore

/// Creating a replacement for an empty local registry cannot revive a retired space or execution history.
public struct NativeReviewedLocalBookCreation: Hashable, Sendable {
    public let operationID: UUID
    public let registry: NativeLocalRegistryRead
    public let book: NativeLocalBook
    /// A new book is added next to the existing books with fresh identities. A book that joins iCloud sync
    /// takes the identity of the book in iCloud instead.
    public init(operationID: UUID = UUID(), registry: NativeLocalRegistryRead, book: NativeLocalBook) throws {
        guard !registry.books.contains(where: { $0.spaceID == book.spaceID || $0.storeID == book.storeID }),
            case .restored = book.location
        else { throw DomainValidationError.scopeMismatch }
        self.operationID = operationID; self.registry = registry; self.book = book
    }
}

public struct NativeLocalBookCreationReceipt: Hashable, Sendable {
    public let operationID: UUID
    public let canonicalDigest: Data
    public let book: NativeLocalBook
    public let acceptedAt: Date
    public init(operationID: UUID, canonicalDigest: Data, book: NativeLocalBook, acceptedAt: Date) throws {
        guard canonicalDigest.count == 32, acceptedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("local creation receipt")
        }
        self.operationID = operationID; self.canonicalDigest = canonicalDigest
        self.book = book; self.acceptedAt = acceptedAt
    }
}

public struct NativeLocalBookCreationAcceptance: Hashable, Sendable {
    public let receipt: NativeLocalBookCreationReceipt
    public let registry: NativeLocalRegistryRead
    public init(receipt: NativeLocalBookCreationReceipt, registry: NativeLocalRegistryRead) {
        self.receipt = receipt; self.registry = registry
    }
}

public struct NativeLocalBookCreationTombstone: Hashable, Sendable {
    public let operationID: UUID
    public let canonicalDigest: Data
    public let spaceID: SpaceID
    public let storeID: UUID
    public let directoryID: UUID
    public let retiredAt: Date
    public init(
        operationID: UUID, canonicalDigest: Data, spaceID: SpaceID, storeID: UUID, directoryID: UUID, retiredAt: Date
    ) throws {
        guard canonicalDigest.count == 32, retiredAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("local creation retirement")
        }
        self.operationID = operationID; self.canonicalDigest = canonicalDigest
        self.spaceID = spaceID; self.storeID = storeID; self.directoryID = directoryID; self.retiredAt = retiredAt
    }
}

public enum NativeLocalBookCreationLookup: Hashable, Sendable {
    case accepted(NativeLocalBookCreationReceipt)
    case deleted(NativeLocalBookCreationTombstone)
}
