import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeDataDeliveryTests {
    @Test func actualRecordCSVPreparationUsesReviewedDurableDeliveryWithoutClaimingFullBackup() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: .recordCSV)
        guard case .recordCSV(let bytes) = prepared.payload else { Issue.record("CSV output kind changed"); return }
        #expect(try NativeRecordCSVEncoder().encode(fixture.archive) == bytes)
        #expect(prepared.suggestedFilename.hasSuffix(".csv"))
        let job = try await fixture.job(prepared: prepared)
        await #expect(throws: DomainValidationError.invalidState("unreviewed local artifact")) {
            _ = try await job.begin(operationID: prepared.id)
        }
        try await job.approveReadableDisclosure(operationID: prepared.id)
        let attempt = try await job.begin(operationID: prepared.id)
        #expect(attempt.bytes == bytes)
        try await job.record(.unknown, operationID: prepared.id, attemptID: attempt.id)
        try await job.retry(operationID: prepared.id)
        #expect(try await job.begin(operationID: prepared.id).bytes == bytes)
    }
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
        #expect(try NativeDataArchiveCodec.decode(plaintext.plaintext) == fixture.archive)
        #expect(backup.bytes.range(of: Data("Synthetic delivery account".utf8)) == nil)
        #expect(backup.bytes.range(of: Data(backup.recoveryCode.displayText.utf8)) == nil)
        #expect(!String(reflecting: prepared).contains(backup.recoveryCode.displayText))
        #expect(!String(describing: prepared.customMirror).contains(backup.recoveryCode.displayText))
    }
    @Test func cancellationDuringActualEncodingCannotReturnReadyBytes() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let preparation = NativeDataDeliveryPreparation(
            encoder: CancellationBoundaryEncoder(), protection: CryptoKitNativeBackupProtection(),
            recordCSV: NativeRecordCSVEncoder())
        let task = Task { try preparation.prepare(fixture.archive, format: .json) }
        switch await task.result {
        case .success: Issue.record("Cancelled preparation returned a ready artifact")
        case .failure(let error): #expect(error is CancellationError)
        }
    }

    @Test(arguments: [NativeDataDeliveryFormat.json, .protectedBackup])
    func suggestedFilenameIdentifiesTheOriginalPreparedArtifact(format: NativeDataDeliveryFormat) async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let prepared = try fixture.preparation.prepare(fixture.archive, format: format)
        #expect(prepared.suggestedFilename.contains(prepared.id.uuidString))
        #expect(prepared.suggestedFilename.hasSuffix(format == .json ? ".json" : ".backup"))
        let job = try await fixture.job(prepared: prepared)
        if case .protectedBackup(let backup) = prepared.payload {
            try await job.confirmRecoveryCode(backup.recoveryCode, operationID: prepared.id)
        } else {
            try await job.approveReadableDisclosure(operationID: prepared.id)
        }
        let first = try await job.begin(operationID: prepared.id)
        try await job.record(.cancelled, operationID: prepared.id, attemptID: first.id)
        try await job.retry(operationID: prepared.id)
        _ = try await job.begin(operationID: prepared.id)
        #expect(try await job.snapshot().prepared.suggestedFilename == prepared.suggestedFilename)
    }

}

struct DataDeliveryFixture {
    let root: URL
    let archive: NativeDataArchive
    var preparation: NativeDataDeliveryPreparation {
        .init(
            encoder: NativeDataArchiveEncoder(), protection: CryptoKitNativeBackupProtection(),
            recordCSV: NativeRecordCSVEncoder())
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
            connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: read))))
        let personal = try NativeDataPersonalPreferences(
            entry: .init(), currency: .init(reportingCurrency: .eur), notifications: .fresh(),
            presentation: .init(appearance: .init(), interface: .init(), deviceAuthenticationEnabled: false))
        return try .init(
            root: root,
            archive: .init(
                capturedAt: instant, books: [book], preferences: personal,
                evidence: .init(protectedRestores: [], deliveryHistory: []))
        )
    }
    func job(prepared: NativePreparedDataDelivery) async throws -> NativeDataDeliveryJob {
        let source = try #require(archive.books.first?.source)
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic delivery owner")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: root.appending(path: "ledger.sqlite"),
            currentSpaceID: source.basis.spaceID, owner: owner)
        let current = try await registry.read()
        let store = SwiftDataDeferredDeliveryStore(
            rootURL: root, owner: owner,
            protection: CryptoKitDataOperationalProtection(keys: DeliveryLifecycleKeyStore()))
        return try await .retain(prepared: prepared, registry: current.basis, store: store)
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

/// A controlled key lifetime for lifecycle tests; device Keychain evidence uses a separate temporary Keychain.
private actor DeliveryLifecycleKeyStore: NativeDataOperationalKeyStore {
    var keys: [UUID: Data] = [:]
    func key(registryStoreID: UUID, artifactID: UUID, createIfMissing: Bool) throws -> Data {
        if let value = keys[artifactID] { return value }
        guard createIfMissing else { throw NativeDataOperationalProtectionError.unavailable }
        let value = Data(UUID().uuidString.prefix(32).utf8); keys[artifactID] = value; return value
    }
    func remove(registryStoreID: UUID, artifactID: UUID) { keys[artifactID] = nil }
}
