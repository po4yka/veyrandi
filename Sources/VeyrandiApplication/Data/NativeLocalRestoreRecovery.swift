public import Foundation
public import VeyrandiCore

/// Protected review input. Neither the archive plaintext nor its recovery code is stored here.
public struct NativeProtectedLocalRestore: Hashable, Sendable {
    public let identity: NativeRestoreIntentIdentity
    public let registryBasis: NativeLocalRegistryBasis
    public let sourceSpaceID: SpaceID?
    public let canonicalDigest: Data
    public let backupCiphertext: Data
    public let protectedContext: Data
    public init(
        identity: NativeRestoreIntentIdentity, registryBasis: NativeLocalRegistryBasis, sourceSpaceID: SpaceID?,
        canonicalDigest: Data, backupCiphertext: Data, protectedContext: Data
    ) throws {
        guard canonicalDigest.count == 32, !backupCiphertext.isEmpty,
            backupCiphertext.count <= NativeBackupLimits.artifactBytes,
            !protectedContext.isEmpty, protectedContext.count <= 96 * 1024
        else { throw DomainValidationError.invalidValue("protected restore intent") }
        self.identity = identity; self.registryBasis = registryBasis; self.sourceSpaceID = sourceSpaceID
        self.canonicalDigest = canonicalDigest; self.backupCiphertext = backupCiphertext
        self.protectedContext = protectedContext
    }
}

/// What a backup keeps of a restore that waits: its identity, the digest of its review, and the size and SHA-256
/// checksum of the earlier backup. It holds no backup bytes and no protected review, so one backup never holds
/// another.
public struct NativePendingRestoreEvidence: Hashable, Sendable {
    public let identity: NativeRestoreIntentIdentity
    public let registryBasis: NativeLocalRegistryBasis
    public let sourceSpaceID: SpaceID?
    public let canonicalDigest: Data
    public let backupByteCount: Int
    public let backupChecksum: String

    public init(_ intent: NativeProtectedLocalRestore) {
        identity = intent.identity; registryBasis = intent.registryBasis; sourceSpaceID = intent.sourceSpaceID
        canonicalDigest = intent.canonicalDigest; backupByteCount = intent.backupCiphertext.count
        backupChecksum = NativeAttachmentContent.checksum(intent.backupCiphertext)
    }

    public init(
        identity: NativeRestoreIntentIdentity, registryBasis: NativeLocalRegistryBasis, sourceSpaceID: SpaceID?,
        canonicalDigest: Data, backupByteCount: Int, backupChecksum: String
    ) throws {
        guard canonicalDigest.count == 32, (1...NativeBackupLimits.artifactBytes).contains(backupByteCount),
            backupChecksum.count == 64
        else { throw DomainValidationError.invalidValue("pending restore evidence") }
        self.identity = identity; self.registryBasis = registryBasis; self.sourceSpaceID = sourceSpaceID
        self.canonicalDigest = canonicalDigest; self.backupByteCount = backupByteCount
        self.backupChecksum = backupChecksum
    }
}

public protocol NativeLocalRestoreIntentEncoding: Sendable {
    func encode(_ review: NativeReviewedLocalRestore) throws -> Data
    func decode(_ bytes: Data, archive: NativeDataArchive) throws -> NativeReviewedLocalRestore
    func digest(_ review: NativeReviewedLocalRestore) throws -> Data
}

public enum NativeLocalRestorePreparationLookup: Hashable, Sendable {
    case absent
    case pending(NativeProtectedLocalRestore)
    case cancelled
    case accepted(NativeLocalRestoreReceipt)
    case deleted(NativeLocalRestoreTombstone)
}

/// Execution and cancellation use the same source, registry and pending-intent gates.
public protocol NativeLocalRestoreRecoveryStore: Sendable {
    func inspectRestorePreparation(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalRestorePreparationLookup
    func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) async throws
    func pendingRestores() async throws -> [NativeProtectedLocalRestore]
    func pendingRestore(operationID: UUID) async throws -> NativeProtectedLocalRestore?
    func executeRetained(_ review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date)
        async throws
        -> NativeLocalRestoreAcceptance
    func abandonRestore(_ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis) async throws
        -> NativeLocalRestoreLookup?
    func restoreResults() async throws -> [NativeLocalRestoreLookup]
}

public struct NativeRecoveredLocalRestore: Hashable, Sendable {
    public let review: NativeReviewedLocalRestore
    public let intent: NativeProtectedLocalRestore
    public init(review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore) {
        self.review = review; self.intent = intent
    }
}

public struct NativeLocalRestoreRecovery: Sendable {
    private let store: any NativeLocalRestoreRecoveryStore
    private let encoding: any NativeLocalRestoreIntentEncoding
    private let archives: any NativeDataArchiveEncoding
    private let backup: any NativeBackupProtection
    private let protection: any NativeRestoreIntentProtection
    public init(
        store: any NativeLocalRestoreRecoveryStore, encoding: any NativeLocalRestoreIntentEncoding,
        archives: any NativeDataArchiveEncoding, backup: any NativeBackupProtection,
        protection: any NativeRestoreIntentProtection
    ) {
        self.store = store; self.encoding = encoding; self.archives = archives
        self.backup = backup; self.protection = protection
    }
    public func retain(
        opened: NativeOpenedDataRestore, review: NativeReviewedLocalRestore, recoveryCode: NativeBackupRecoveryCode
    ) async throws -> NativeProtectedLocalRestore {
        try authenticate(opened: opened, review: review, recoveryCode: recoveryCode)
        let identity = NativeRestoreIntentIdentity(operationID: review.operationID, sourceArtifactID: opened.artifactID)
        let context = try protection.seal(encoding.encode(review), identity: identity, recoveryCode: recoveryCode)
        let intent = try NativeProtectedLocalRestore(
            identity: identity, registryBasis: review.registry.basis,
            sourceSpaceID: review.registry.selectedSpaceID, canonicalDigest: encoding.digest(review),
            backupCiphertext: opened.ciphertext, protectedContext: context)
        try await store.retain(intent, review: review)
        return intent
    }
    public func authenticate(
        opened: NativeOpenedDataRestore, review: NativeReviewedLocalRestore, recoveryCode: NativeBackupRecoveryCode
    ) throws {
        let authenticated = try backup.open(opened.ciphertext, recoveryCode: recoveryCode)
        guard authenticated.artifactID == opened.artifactID, opened.archive == review.archive,
            try archives.decode(authenticated.plaintext) == review.archive
        else { throw DomainValidationError.conflict }
    }
    public func recover(
        operationID: UUID, recoveryCode: NativeBackupRecoveryCode
    ) async throws -> NativeRecoveredLocalRestore {
        guard let intent = try await store.pendingRestore(operationID: operationID) else {
            throw DomainValidationError.conflict
        }
        return try recover(intent: intent, recoveryCode: recoveryCode)
    }
    public func recover(
        intent: NativeProtectedLocalRestore, recoveryCode: NativeBackupRecoveryCode
    ) throws -> NativeRecoveredLocalRestore {
        let authenticated = try backup.open(intent.backupCiphertext, recoveryCode: recoveryCode)
        guard authenticated.artifactID == intent.identity.sourceArtifactID else { throw DomainValidationError.conflict }
        let context = try protection.open(
            intent.protectedContext, identity: intent.identity, recoveryCode: recoveryCode)
        let review = try encoding.decode(context, archive: archives.decode(authenticated.plaintext))
        guard review.operationID == intent.identity.operationID, review.registry.basis == intent.registryBasis,
            review.registry.selectedSpaceID == intent.sourceSpaceID,
            try encoding.digest(review) == intent.canonicalDigest
        else { throw DomainValidationError.conflict }
        try Task.checkCancellation()
        return .init(review: review, intent: intent)
    }
    public func execute(
        review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date
    ) async throws -> NativeLocalRestoreAcceptance {
        try await store.executeRetained(review, intent: intent, at: instant)
    }
}
