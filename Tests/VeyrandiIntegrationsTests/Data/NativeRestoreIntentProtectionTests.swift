import Foundation
import Testing
import VeyrandiApplication
import VeyrandiIntegrations

struct NativeRestoreIntentProtectionTests {
    @Test("A fresh nonce and purpose-separated derived key protect the exact original restore intent")
    func actualIntentAuthenticatesOriginalScopeWithoutStoringRecoveryCode() throws {
        let backup = try CryptoKitNativeBackupProtection().seal(Data("Synthetic original archive".utf8))
        let identity = NativeRestoreIntentIdentity(operationID: UUID(), sourceArtifactID: backup.artifactID)
        let plaintext = Data("Synthetic original registry, authority, destinations and digest".utf8)
        let protection = CryptoKitRestoreIntentProtection()
        let first = try protection.seal(plaintext, identity: identity, recoveryCode: backup.recoveryCode)
        let second = try protection.seal(plaintext, identity: identity, recoveryCode: backup.recoveryCode)
        #expect(first != second)
        #expect(first.range(of: plaintext) == nil)
        #expect(first.range(of: Data(backup.recoveryCode.displayText.utf8)) == nil)
        #expect(try protection.open(first, identity: identity, recoveryCode: backup.recoveryCode) == plaintext)
        #expect(throws: (any Error).self) {
            try protection.open(
                first, identity: .init(operationID: UUID(), sourceArtifactID: identity.sourceArtifactID),
                recoveryCode: backup.recoveryCode)
        }
        #expect(throws: (any Error).self) {
            try protection.open(backup.bytes, identity: identity, recoveryCode: backup.recoveryCode)
        }
        let other = try CryptoKitNativeBackupProtection().seal(Data("Another synthetic archive".utf8))
        #expect(throws: (any Error).self) {
            try protection.open(first, identity: identity, recoveryCode: other.recoveryCode)
        }
        var damaged = first
        damaged[damaged.count / 2] ^= 1
        #expect(throws: (any Error).self) {
            try protection.open(damaged, identity: identity, recoveryCode: backup.recoveryCode)
        }
    }
    @Test("Bounds, foreign artifacts and authenticated purpose reject before intent recovery")
    func malformedIntentNeverProducesReviewInputs() throws {
        let code = try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 3, count: 32))
        let identity = NativeRestoreIntentIdentity(operationID: UUID(), sourceArtifactID: UUID())
        let protection = CryptoKitRestoreIntentProtection()
        #expect(throws: NativeBackupProtectionError.tooLarge) {
            try protection.seal(
                Data(repeating: 0, count: CryptoKitRestoreIntentProtection.maximumPlaintextBytes + 1),
                identity: identity, recoveryCode: code)
        }
        #expect(throws: NativeBackupProtectionError.tooLarge) {
            try protection.open(
                Data(repeating: 0, count: CryptoKitRestoreIntentProtection.maximumEnvelopeBytes + 1),
                identity: identity, recoveryCode: code)
        }
        let encrypted = try protection.seal(Data("Synthetic intent".utf8), identity: identity, recoveryCode: code)
        #expect(throws: NativeBackupProtectionError.failedAuthentication) {
            try protection.open(
                encrypted, identity: .init(operationID: identity.operationID, sourceArtifactID: UUID()),
                recoveryCode: code)
        }
        var envelope = try #require(JSONSerialization.jsonObject(with: encrypted) as? [String: String])
        let encodedHeader = try #require(envelope["header"])
        let headerBytes = try #require(Data(base64Encoded: encodedHeader))
        var header = try #require(JSONSerialization.jsonObject(with: headerBytes) as? [String: Any])
        header["purpose"] = "veyrandi-native-backup"
        envelope["header"] = try JSONSerialization.data(withJSONObject: header, options: [.sortedKeys])
            .base64EncodedString()
        let changedPurpose = try JSONSerialization.data(withJSONObject: envelope, options: [.sortedKeys])
        #expect(throws: NativeBackupProtectionError.unsupportedFormat) {
            try protection.open(changedPurpose, identity: identity, recoveryCode: code)
        }
    }

    @Test("Cancellation does not return intent bytes or recovered review inputs")
    func cancellationWithholdsProtectedIntent() async throws {
        let code = try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 4, count: 32))
        let identity = NativeRestoreIntentIdentity(operationID: UUID(), sourceArtifactID: UUID())
        let protection = CryptoKitRestoreIntentProtection()
        let bytes = try protection.seal(Data("Synthetic intent".utf8), identity: identity, recoveryCode: code)
        let seal = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try protection.seal(Data("Synthetic intent".utf8), identity: identity, recoveryCode: code)
        }
        let open = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try protection.open(bytes, identity: identity, recoveryCode: code)
        }
        await #expect(throws: CancellationError.self) { try await seal.value }
        await #expect(throws: CancellationError.self) { try await open.value }
    }

}
