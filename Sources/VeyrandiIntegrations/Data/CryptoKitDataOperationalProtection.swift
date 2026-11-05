import CryptoKit
public import Foundation
public import VeyrandiApplication
import VeyrandiCore

/// Keychain-bound local operational storage. It is not a portable backup or a recovery authority.
public struct CryptoKitDataOperationalProtection: NativeDataOperationalProtection {
    let keys: any NativeDataOperationalKeyStore
    private static let maximum = NativeBackupLimits.retainedBytes
    public init(keys: any NativeDataOperationalKeyStore) { self.keys = keys }
    public func seal(_ plaintext: Data, context: NativeDataOperationalContext) async throws -> Data {
        guard plaintext.count <= Self.maximum else { throw NativeDataOperationalProtectionError.tooLarge }
        try Task.checkCancellation()
        let key = try await derivedKey(context, create: true)
        let box = try AES.GCM.seal(plaintext, using: key, authenticating: header(context))
        guard let combined = box.combined else { throw NativeDataOperationalProtectionError.invalidEnvelope }
        try Task.checkCancellation()
        return Data([1]) + combined
    }
    public func open(_ ciphertext: Data, context: NativeDataOperationalContext) async throws -> Data {
        guard ciphertext.count <= Self.maximum + 29 else { throw NativeDataOperationalProtectionError.tooLarge }
        guard ciphertext.count >= 29, ciphertext.first == 1 else {
            throw NativeDataOperationalProtectionError.invalidEnvelope
        }
        try Task.checkCancellation()
        let key = try await derivedKey(context, create: false)
        do {
            let box = try AES.GCM.SealedBox(combined: ciphertext.dropFirst())
            let bytes = try AES.GCM.open(box, using: key, authenticating: header(context))
            try Task.checkCancellation()
            return bytes
        } catch is CancellationError { throw CancellationError() } catch {
            throw NativeDataOperationalProtectionError.authenticationFailed
        }
    }
    public func removeKey(context: NativeDataOperationalContext) async throws {
        try await keys.remove(registryStoreID: context.registry.storeID, artifactID: context.artifactID)
    }
    private func derivedKey(_ context: NativeDataOperationalContext, create: Bool) async throws -> SymmetricKey {
        let material = try await keys.key(
            registryStoreID: context.registry.storeID, artifactID: context.artifactID, createIfMissing: create)
        guard material.count == 32 else { throw NativeDataOperationalProtectionError.unavailable }
        return HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: material),
            salt: Data(context.registry.storeID.uuidString.utf8),
            info: Data("veyrandi-local-deferred-delivery-v1".utf8), outputByteCount: 32)
    }
    private func header(_ context: NativeDataOperationalContext) -> Data {
        let fields =
            [
                "veyrandi-local-deferred-delivery", "1", context.artifactID.uuidString,
                context.registry.storeID.uuidString, context.registry.principal.rawValue.uuidString,
                String(context.registry.revision.rawValue), String(context.revision.rawValue),
            ]
            + context.sourceSpaceIDs.map { $0.rawValue.uuidString }
        return Data(fields.joined(separator: "\n").utf8)
    }
}
