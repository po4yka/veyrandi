public import Foundation
public import VeyrandiCore

public enum NativeDataOperationalProtectionError: Error, Equatable, Sendable {
    case unavailable, invalidEnvelope, authenticationFailed, tooLarge
}

/// Device-only operational storage is separate from a user's portable backup recovery code.
public protocol NativeDataOperationalKeyStore: Sendable {
    func key(registryStoreID: UUID, artifactID: UUID, createIfMissing: Bool) async throws -> Data
    func remove(registryStoreID: UUID, artifactID: UUID) async throws
}

public struct NativeDataOperationalContext: Hashable, Sendable {
    public let artifactID: UUID
    public let registry: NativeLocalRegistryBasis
    public let revision: Revision
    public let sourceSpaceIDs: [SpaceID]
    public init(
        artifactID: UUID, registry: NativeLocalRegistryBasis, revision: Revision, sourceSpaceIDs: [SpaceID]
    ) throws {
        guard !sourceSpaceIDs.isEmpty, Set(sourceSpaceIDs).count == sourceSpaceIDs.count else {
            throw DomainValidationError.scopeMismatch
        }
        self.artifactID = artifactID; self.registry = registry; self.revision = revision
        self.sourceSpaceIDs = sourceSpaceIDs.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
    }
}

public protocol NativeDataOperationalProtection: Sendable {
    func seal(_ plaintext: Data, context: NativeDataOperationalContext) async throws -> Data
    func open(_ ciphertext: Data, context: NativeDataOperationalContext) async throws -> Data
    func removeKey(context: NativeDataOperationalContext) async throws
}
