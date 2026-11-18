import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeProtectedRestoreWire: Codable {
    let format: String
    let operationID: UUID
    let sourceArtifactID: UUID
    let registryBasis: NativeLocalRegistryBasisWire
    let sourceSpaceID: UUID?
    let canonicalDigest: Data
    let backupCiphertext: Data
    let protectedContext: Data
    init(_ value: NativeProtectedLocalRestore) {
        format = "veyrandi-native-protected-restore"
        operationID = value.identity.operationID; sourceArtifactID = value.identity.sourceArtifactID
        registryBasis = .init(value.registryBasis); sourceSpaceID = value.sourceSpaceID?.rawValue
        canonicalDigest = value.canonicalDigest; backupCiphertext = value.backupCiphertext
        protectedContext = value.protectedContext
    }
    func value() throws -> NativeProtectedLocalRestore {
        guard format == "veyrandi-native-protected-restore" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            identity: .init(operationID: operationID, sourceArtifactID: sourceArtifactID),
            registryBasis: registryBasis.value(), sourceSpaceID: sourceSpaceID.map(SpaceID.init),
            canonicalDigest: canonicalDigest, backupCiphertext: backupCiphertext, protectedContext: protectedContext)
    }
}

/// The archive form of a waiting restore: evidence only, with no backup bytes.
struct NativePendingRestoreEvidenceWire: Codable {
    let operationID: UUID
    let sourceArtifactID: UUID
    let registryBasis: NativeLocalRegistryBasisWire
    let sourceSpaceID: UUID?
    let canonicalDigest: Data
    let backupByteCount: Int
    let backupChecksum: String
    init(_ value: NativePendingRestoreEvidence) {
        operationID = value.identity.operationID; sourceArtifactID = value.identity.sourceArtifactID
        registryBasis = .init(value.registryBasis); sourceSpaceID = value.sourceSpaceID?.rawValue
        canonicalDigest = value.canonicalDigest; backupByteCount = value.backupByteCount
        backupChecksum = value.backupChecksum
    }
    func value() throws -> NativePendingRestoreEvidence {
        try .init(
            identity: .init(operationID: operationID, sourceArtifactID: sourceArtifactID),
            registryBasis: registryBasis.value(), sourceSpaceID: sourceSpaceID.map(SpaceID.init),
            canonicalDigest: canonicalDigest, backupByteCount: backupByteCount, backupChecksum: backupChecksum)
    }
}
