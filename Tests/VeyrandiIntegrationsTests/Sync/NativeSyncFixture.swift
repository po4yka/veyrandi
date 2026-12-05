import Foundation
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence

@testable import VeyrandiIntegrations

actor NativeSyncTestCloud: NativeSyncTransport {
    private(set) var key: NativeSyncKeyRecord?
    private var envelopes: [UUID: (envelope: NativeSyncEnvelope, change: Int)] = [:]
    private(set) var change = 0
    private var zoneGeneration: String?
    func setRecoveryRecord(_ record: NativeSyncKeyRecord?) { key = record }
    var available = true
    var failCreate = false

    func removeDataZone() { hasZone = false; envelopes.removeAll() }
    private(set) var hasZone = true
    private(set) var deleteRequests = 0
    private var deleteFailures: [NativeSyncCopyFailure] = []
    var deleteLandsBeforeFailure = false
    var holdsFailure: NativeSyncCopyFailure?
    func failDeletes(_ failures: [NativeSyncCopyFailure], landing: Bool = false) {
        deleteFailures = failures
        deleteLandsBeforeFailure = landing
    }
    func failHolds(_ failure: NativeSyncCopyFailure?) { holdsFailure = failure }
    private var onDelete: (@Sendable () async -> Void)?
    private var onUpload: (@Sendable () async -> Void)?
    func observeDelete(_ observer: @escaping @Sendable () async -> Void) { onDelete = observer }
    func observeUpload(_ observer: @escaping @Sendable () async -> Void) { onUpload = observer }
    private var onFetch: (@Sendable () async -> Void)?
    func observeFetch(_ observer: @escaping @Sendable () async -> Void) { onFetch = observer }
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws {
        deleteRequests += 1
        await onDelete?()
        guard account == target.account else { throw NativeSyncCopyFailure.denied }
        guard key?.generation == target.generation else { return }
        if deleteFailures.isEmpty || deleteLandsBeforeFailure {
            hasZone = false; key = nil; envelopes = [:]
        }
        if !deleteFailures.isEmpty { throw deleteFailures.removeFirst() }
    }
    func removeCurrentCopy(spaceID: SpaceID) async throws {
        guard let key else { throw NativeSyncError.notEnabled }
        try await deleteCloudCopy(spaceID: spaceID, target: .init(account: account, generation: key.generation))
    }
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) throws -> Bool {
        if let holdsFailure { throw holdsFailure }
        return (hasZone && zoneGeneration == target.generation)
            || (includingRecoveryKey && key?.generation == target.generation)
    }
    private(set) var account = "account-a"
    func signIn(_ value: String) { account = value }
    func accountIdentity() -> String? { available ? account : nil }
    func setAvailable(_ value: Bool) { available = value }
    var createLandsBeforeFailure = false
    func setFailCreate(_ value: Bool, landing: Bool = false) {
        failCreate = value
        createLandsBeforeFailure = landing
    }
    func accountAvailable() -> Bool { available }
    func keyRecord(spaceID: SpaceID) -> NativeSyncKeyRecord? { hasZone ? key : nil }
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) throws {
        guard !failCreate || createLandsBeforeFailure else { throw NativeSyncError.transport }
        guard key == nil else { throw NativeSyncError.alreadyEnabled }
        key = record
        zoneGeneration = record.generation
        hasZone = true
        if failCreate { throw NativeSyncError.transport }
    }
    func upload(_ values: [NativeSyncEnvelope], spaceID: SpaceID) async -> Set<UUID> {
        await onUpload?()
        guard hasZone else { return [] }
        for value in values {
            change += 1
            let creator = envelopes[value.header.objectID]?.envelope.creator ?? account
            let written =
                (try? NativeSyncEnvelope(header: value.header, sealed: value.sealed, creator: creator, writer: account))
                ?? value
            envelopes[value.header.objectID] = (written, change)
        }
        return Set(values.map(\.header.objectID))
    }
    private var deletions: [UUID: Int] = [:]
    func deleteRecord(_ object: UUID) {
        guard envelopes.removeValue(forKey: object) != nil else { return }
        change += 1
        deletions[object] = change
    }
    func fetch(
        spaceID: SpaceID, after token: Data?
    ) async throws -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?) {
        await onFetch?()
        guard hasZone else { throw NativeSyncError.cloudCopyRemoved }
        let since = token.flatMap { String(bytes: $0, encoding: .utf8) }.flatMap { Int($0) } ?? 0
        let changed = envelopes.values.filter { $0.change > since }.sorted { $0.change < $1.change }.map(\.envelope)
        let deleted = Set(deletions.filter { $0.value > since && envelopes[$0.key] == nil }.keys)
        return (changed, deleted, Data(String(change).utf8))
    }
    var count: Int { envelopes.values.count { $0.envelope.header.format == NativeSyncHeader.format } }
    func tamper(_ object: UUID) throws {
        guard let stored = envelopes[object] else { return }
        var bytes = stored.envelope.sealed
        bytes[bytes.count - 1] ^= 0xFF
        change += 1
        envelopes[object] = (
            try NativeSyncEnvelope(header: stored.envelope.header, sealed: bytes, writer: stored.envelope.writer),
            change
        )
    }
}

actor NativeSyncTestKeys: NativeSyncKeyStore {
    private var vaults: [SpaceID: NativeSyncVault] = [:]
    private var grants: [SpaceID: NativeSyncGrantKey] = [:]
    private var failsNextWrite = false
    func vault(spaceID: SpaceID) -> NativeSyncVault? { vaults[spaceID] }
    func write(_ vault: NativeSyncVault) throws {
        if failsNextWrite {
            failsNextWrite = false
            throw NativeSyncError.transport
        }
        guard vault.counter == vaults[vault.spaceID]?.counter ?? 0 else { throw NativeSyncError.operationConflict }
        var next = vault
        next.counter = (vaults[vault.spaceID]?.counter ?? 0) + 1
        vaults[vault.spaceID] = next
    }
    func removeVault(spaceID: SpaceID) { vaults[spaceID] = nil }
    func grantKey(spaceID: SpaceID) -> NativeSyncGrantKey? { grants[spaceID] }
    func saveGrantKey(_ key: NativeSyncGrantKey, spaceID: SpaceID) { grants[spaceID] = key }
    func removeGrantKey(spaceID: SpaceID) { grants[spaceID] = nil }
    func failNextEpochSave() { failsNextWrite = true }
}

struct NativeSyncTestDevice {
    let ledger: SwiftDataLedgerRepository
    let engine: NativeSyncEngine
    let space: SpaceID
    let deviceID = UUID()
    let directory: URL
    let keys = NativeSyncTestKeys()
    var state: NativeSyncStateDisk { NativeSyncStateDisk(root: directory) }

    init(
        space: SpaceID, cloud: NativeSyncTestCloud, name: String = "Synthetic device", participant: String? = nil,
        restoration: LedgerRestoredBook? = nil, relatedTransport: (any NativeRelatedTransport)? = nil
    ) throws {
        self.space = space
        directory = FileManager.default.temporaryDirectory.appending(path: "sync-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let owner = try LocalIdentity(displayName: "Synthetic device owner")
        if let restoration {
            let descriptor = try NativeLocalBook(
                spaceID: space, storeID: UUID(), name: name, location: .current(ledgerFilename: "ledger.sqlite"))
            _ = try NativeLocalDataDisk.install(
                restoration: restoration, descriptor: descriptor, root: directory, owner: owner)
        }
        let repository = try SwiftDataLedgerRepository(
            storeURL: directory.appending(path: "ledger.sqlite"), spaceID: space,
            localOwner: owner, syncRoot: directory,
            clock: { NativeSyncRecords.clock })
        ledger = repository
        engine = NativeSyncEngine(
            spaceID: space,
            services: .init(
                ledger: ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: keys,
                state: NativeSyncStateDisk(root: directory),
                related: relatedTransport.map { NativeRelatedSyncDisk(ledger: repository, transport: $0) },
                device: .init(id: deviceID, name: name, participant: { participant })))
    }

    func book() async throws -> LedgerBook { try await ledger.read(spaceID: space).ledger }

    func recordID() async throws -> UUID {
        guard let key = await keys.grantKey(spaceID: space) else { throw NativeSyncError.missingKey }
        return key.syncID.recordID
    }

    @discardableResult
    func commit(
        _ operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision] = [], at instant: Date
    ) async throws -> LedgerCommand {
        let read = try await ledger.read(spaceID: space)
        let command = try LedgerCommand(
            identity: .init(
                operationID: UUID(), payloadDigest: UUID().uuidString, expectedRevisions: expected),
            operations: operations, authorDeviceID: deviceID)
        _ = try await ledger.commit(command, expectedBasis: read.basis, at: instant)
        return command
    }

    func remove() { try? FileManager.default.removeItem(at: directory) }
}

struct NativeSyncRecords {
    let space = SpaceID()
    static let clock = Date(timeIntervalSince1970: 1_790_208_000)
    let start = NativeSyncRecords.clock
    let day: FinancialDate
    let account: Account
    let unit: AccountUnit
    let opening: AccountOpening

    init() throws {
        day = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: start)
        account = try Account(metadata: metadata, name: "Synthetic account", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        opening = try AccountOpening(metadata: metadata, unit: unit, amount: Money("500", currency: .eur), date: day)
    }

    var setup: [LedgerCommandOperation] { [.account(account), .unit(unit), .opening(opening)] }

    func expense(_ amount: String, note: String? = nil, id: EntityID<LedgerEvent> = .init()) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: space, createdAt: start)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money(amount, currency: .eur))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
            amount: Money("-" + amount, currency: .eur))
        return try LedgerEvent(
            id: id, metadata: metadata, dates: .init(financialDate: day, recordedAt: start),
            content: .init(components: [component], movements: [move], annotations: .init(note: note)))
    }

    func edit(_ event: LedgerEvent, note: String) throws -> (LedgerEvent, [ExpectedLedgerRevision]) {
        let edited = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(
                components: event.components, movements: event.movements, annotations: .init(note: note)))
        return (edited, [.init(target: .event(.init(spaceID: space, id: event.id)), revision: event.metadata.revision)])
    }
}

actor NativeRelatedTestStorage {
    struct RecordID: Hashable {
        let object: NativeRelatedObject
        let space: SpaceID
        let account: String?
    }

    private var objects: [RecordID: (NativeRelatedVersion, Data)] = [:]
    private var downloads: [RecordID: Int] = [:]
    private var stopDeletion = false
    func interruptNextBlobRemoval() { stopDeletion = true }

    func ciphertext(_ id: RecordID) -> Data? { objects[id]?.1 }
    func downloadCount(_ id: RecordID) -> Int { downloads[id, default: 0] }

    func version(_ id: RecordID) -> NativeRelatedVersion? { objects[id]?.0 }

    func fetch(_ id: RecordID, version: NativeRelatedVersion) throws -> Data {
        guard let record = objects[id], record.0 == version else { throw NativeSyncError.operationConflict }
        downloads[id, default: 0] += 1
        return record.1
    }

    func retire(
        _ ids: [RecordID], under anchor: RecordID, version: NativeRelatedVersion
    ) throws -> NativeRelatedVersion {
        guard objects[anchor]?.0 == version else { throw NativeSyncError.operationConflict }
        if stopDeletion {
            stopDeletion = false
            throw NativeSyncError.transport
        }
        for id in ids { objects[id] = nil }
        return version
    }

    func save(_ data: Data, id: RecordID, epoch: Int, replacing tag: String?) throws -> NativeRelatedVersion {
        guard objects[id]?.0.tag == tag else { throw NativeSyncError.operationConflict }
        let version = NativeRelatedVersion(tag: UUID().uuidString, epoch: epoch)
        objects[id] = (version, data)
        return version
    }
}

struct NativeRelatedTestTransport: NativeRelatedTransport {
    let storage: NativeRelatedTestStorage
    let account: String

    func id(_ object: NativeRelatedObject, _ space: SpaceID) -> NativeRelatedTestStorage.RecordID {
        .init(object: object, space: space, account: object.personal ? account : nil)
    }

    func version(_ object: NativeRelatedObject, in space: SpaceID) async throws -> NativeRelatedVersion? {
        await storage.version(id(object, space))
    }

    func content(_ object: NativeRelatedObject, in space: SpaceID, version: NativeRelatedVersion) async throws -> Data {
        try await storage.fetch(id(object, space), version: version)
    }

    func retireBlobs(
        _ ids: [UUID], in space: SpaceID, manifest: NativeRelatedVersion
    ) async throws -> NativeRelatedVersion {
        try await storage.retire(ids.map { id(.blob($0), space) }, under: id(.attachments, space), version: manifest)
    }

    func put(_ bytes: Data, object: NativeRelatedObject, in space: SpaceID, epoch: Int, replacing tag: String?)
        async throws -> NativeRelatedVersion
    {
        try await storage.save(bytes, id: id(object, space), epoch: epoch, replacing: tag)
    }
}
