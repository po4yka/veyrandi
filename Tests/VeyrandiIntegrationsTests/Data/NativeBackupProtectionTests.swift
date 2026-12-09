import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

@Suite("Actual native backup protection")
struct NativeBackupProtectionTests {
    @Test("A real ledger archive encrypts to disk with a separate redacted recovery code")
    func authenticatedDiskRoundTrip() async throws {
        let root = FileManager.default.temporaryDirectory.appending(
            path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 100))
        let account = try Account(metadata: metadata, name: "Synthetic protected account", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let day = try FinancialDate(year: 2026, month: 10, day: 14)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100.25", currency: .eur), date: day)
        let owner = try LocalIdentity(displayName: "Synthetic backup owner")
        let storeURL = root.appending(path: "synthetic-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: storeURL, spaceID: space, localOwner: owner, clock: Date.init)
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "synthetic backup setup"),
            operations: [.account(account), .unit(unit), .opening(opening)], authorDeviceID: UUID())
        let initial = try await repository.read(spaceID: space)
        _ = try await repository.commit(command, expectedBasis: initial.basis, at: metadata.createdAt)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: storeURL, spaceID: space, localOwner: owner, clock: Date.init)
        let book = try await reopened.read(spaceID: space).ledger
        let plaintext = try LedgerArchive.encode(book)
        let protection = CryptoKitNativeBackupProtection()
        let first = try protection.seal(plaintext)
        let second = try protection.seal(plaintext)
        #expect(first.artifactID != second.artifactID)
        #expect(first.bytes != second.bytes)
        #expect(first.recoveryCode != second.recoveryCode)
        #expect(first.bytes.range(of: Data(account.name.utf8)) == nil)
        let codeIsAbsentFromArtifact = first.bytes.range(of: Data(first.recoveryCode.displayText.utf8)) == nil
        let descriptionIsRedacted = !String(reflecting: first.recoveryCode).contains(first.recoveryCode.displayText)
        let mirrorIsRedacted = !String(describing: first.recoveryCode.customMirror).contains(
            first.recoveryCode.displayText)
        #expect(codeIsAbsentFromArtifact)
        #expect(descriptionIsRedacted)
        #expect(mirrorIsRedacted)
        let path = root.appending(path: "synthetic.veyrandi-backup")
        try first.bytes.write(to: path, options: .atomic)
        let recoveredCode = try NativeBackupRecoveryCode(displayText: first.recoveryCode.displayText)
        let decrypted = try protection.open(Data(contentsOf: path), recoveryCode: recoveredCode)
        #expect(decrypted.artifactID == first.artifactID)
        #expect(try LedgerArchive.decode(decrypted.plaintext, spaceID: space) == book)
        #expect(throws: NativeBackupProtectionError.failedAuthentication) {
            try protection.open(first.bytes, recoveryCode: second.recoveryCode)
        }
    }
}

extension NativeBackupProtectionTests {
    @Test("Ciphertext and authenticated opaque identity reject tampering without losing the original artifact")
    func authenticationFailures() throws {
        let protection = CryptoKitNativeBackupProtection()
        let plaintext = Data("Synthetic retained source facts".utf8)
        let original = try protection.seal(plaintext)
        var envelope = try JSONDecoder().decode(ProtectionTestEnvelope.self, from: original.bytes)
        envelope.sealed[envelope.sealed.index(before: envelope.sealed.endIndex)] ^= 1
        let damaged = try Self.encode(envelope)
        #expect(throws: NativeBackupProtectionError.failedAuthentication) {
            try protection.open(damaged, recoveryCode: original.recoveryCode)
        }
        envelope = try JSONDecoder().decode(ProtectionTestEnvelope.self, from: original.bytes)
        var header = try JSONDecoder().decode(ProtectionTestHeader.self, from: envelope.header)
        header.artifactID = UUID()
        envelope.header = try Self.encode(header)
        #expect(throws: NativeBackupProtectionError.failedAuthentication) {
            try protection.open(Self.encode(envelope), recoveryCode: original.recoveryCode)
        }
        header.format = 2
        envelope.header = try Self.encode(header)
        #expect(throws: NativeBackupProtectionError.unsupportedFormat) {
            try protection.open(Self.encode(envelope), recoveryCode: original.recoveryCode)
        }
        #expect(try protection.open(original.bytes, recoveryCode: original.recoveryCode).plaintext == plaintext)
    }

    @Test("Recovery input, malformed envelopes and declared size bounds fail before delivery")
    func malformedAndBounds() throws {
        let protection = CryptoKitNativeBackupProtection()
        let original = try protection.seal(Data("Synthetic bounded payload".utf8))
        #expect(throws: NativeBackupProtectionError.invalidRecoveryCode) {
            try NativeBackupRecoveryCode(displayText: "not a recovery code")
        }
        #expect(throws: NativeBackupProtectionError.invalidRecoveryCode) {
            try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 0, count: 31))
        }
        #expect(throws: NativeBackupProtectionError.invalidEnvelope) {
            try protection.open(Data("broken".utf8), recoveryCode: original.recoveryCode)
        }
        #expect(throws: NativeBackupProtectionError.tooLarge) {
            try protection.seal(Data(repeating: 0, count: CryptoKitNativeBackupProtection.maximumPlaintextBytes + 1))
        }
        #expect(throws: NativeBackupProtectionError.tooLarge) {
            try protection.open(
                Data(repeating: 0, count: CryptoKitNativeBackupProtection.maximumEnvelopeBytes + 1),
                recoveryCode: original.recoveryCode)
        }
    }

    private static func encode<Value: Encodable>(_ value: Value) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }
}

private struct ProtectionTestEnvelope: Codable {
    var header: Data
    var sealed: Data
}
private struct ProtectionTestHeader: Codable {
    var format: Int
    var purpose: String
    var artifactID: UUID
}
