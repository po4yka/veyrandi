import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeDataDeliveryTests {
    @Test func jsonPreparationUsesTheCompleteActualAcceptedArchive() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: .json)
        guard case .json(let bytes) = prepared.payload else { Issue.record("JSON changed delivery kind"); return }
        #expect(try NativeDataArchiveCodec.decode(bytes) == fixture.archive)
        #expect(bytes.range(of: Data("Synthetic delivery account".utf8)) != nil)
        #expect(prepared.archive == fixture.archive)
    }

    @Test func protectedPreparationUsesActualCipherAndSeparatelyHeldRecovery() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: .protectedBackup)
        guard case .protectedBackup(let backup) = prepared.payload else { Issue.record("Backup changed kind"); return }
        #expect(prepared.id == backup.artifactID)
        let plaintext = try CryptoKitNativeBackupProtection().open(backup.bytes, recoveryCode: backup.recoveryCode)
        #expect(try NativeDataArchiveCodec.decode(plaintext) == fixture.archive)
        #expect(backup.bytes.range(of: Data("Synthetic delivery account".utf8)) == nil)
        #expect(backup.bytes.range(of: Data(backup.recoveryCode.displayText.utf8)) == nil)
        #expect(!String(reflecting: prepared).contains(backup.recoveryCode.displayText))
        #expect(!String(describing: prepared.customMirror).contains(backup.recoveryCode.displayText))
    }
    @Test func cancellationDuringActualEncodingCannotReturnReadyBytes() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let preparation = NativeDataDeliveryPreparation(
            encoder: CancellationBoundaryEncoder(), protection: CryptoKitNativeBackupProtection())
        let task = Task { try preparation.prepare(fixture.archive, format: .json) }
        switch await task.result {
        case .success: Issue.record("Cancelled preparation returned a ready artifact")
        case .failure(let error): #expect(error is CancellationError)
        }
    }

}

struct DataDeliveryFixture {
    let root: URL
    let archive: NativeDataArchive
    var preparation: NativeDataDeliveryPreparation {
        .init(encoder: NativeDataArchiveEncoder(), protection: CryptoKitNativeBackupProtection())
    }
    static func make() async throws -> Self {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let space = SpaceID(), owner = try LocalIdentity(displayName: "Synthetic delivery owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: root.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner)
        let initial = try await repository.read(spaceID: space)
        let instant = Date(timeIntervalSince1970: 100)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let account = try Account(metadata: metadata, name: "Synthetic delivery account", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let day = try FinancialDate(year: 2026, month: 10, day: 14)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100.25", currency: .eur), date: day)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic delivery setup"),
            operations: [.account(account), .unit(unit), .opening(opening)], authorDeviceID: UUID())
        _ = try await repository.commit(command, expectedBasis: initial.basis, at: instant)
        let read = try await repository.read(spaceID: space)
        let book = try NativeDataBookSnapshot(
            source: read,
            inputs: .init(drafts: [], analysis: [], commandReviews: [], planningDrafts: [], cancelledCommands: []))
        let personal = try NativeDataPersonalPreferences(
            entry: .init(), currency: .init(reportingCurrency: .eur), notifications: .fresh(),
            presentation: .init(appearance: .init(), interface: .init(), deviceAuthenticationEnabled: false))
        return try .init(root: root, archive: .init(capturedAt: instant, books: [book], preferences: personal))
    }
    func dispose() { try? FileManager.default.removeItem(at: root) }
}

/// Controlled cancellation only; the actual current encoder still produces the original bytes.
private struct CancellationBoundaryEncoder: NativeDataArchiveEncoding {
    func encode(_ archive: NativeDataArchive) throws -> Data {
        let bytes = try NativeDataArchiveEncoder().encode(archive)
        withUnsafeCurrentTask { task in task?.cancel() }
        return bytes
    }
    func decode(_ bytes: Data) throws -> NativeDataArchive { try NativeDataArchiveEncoder().decode(bytes) }
}
