import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

/// A private iCloud zone in memory. It keeps what a real zone keeps: the key record and the latest envelope per
/// object, and returns changes after a token.
actor NativeSyncTestCloud: NativeSyncTransport {
    private(set) var key: NativeSyncKeyRecord?
    private var envelopes: [UUID: (envelope: NativeSyncEnvelope, change: Int)] = [:]
    private var change = 0
    var available = true
    var failCreate = false

    /// False after `deleteCloudCopy`, as a deleted zone; `createKeyRecord` makes a new one.
    private(set) var hasZone = true
    private(set) var deleteRequests = 0
    private var deleteFailures: [NativeSyncCopyFailure] = []
    /// The failure lands after iCloud deleted the zone, as a lost response does.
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
    func deleteCloudCopy(spaceID: SpaceID) async throws {
        deleteRequests += 1
        await onDelete?()
        if deleteFailures.isEmpty || deleteLandsBeforeFailure {
            hasZone = false; key = nil; envelopes = [:]
        }
        if !deleteFailures.isEmpty { throw deleteFailures.removeFirst() }
    }
    func holdsCloudCopy(spaceID: SpaceID) throws -> Bool {
        if let holdsFailure { throw holdsFailure }
        return hasZone
    }
    private(set) var account = "account-a"
    func signIn(_ value: String) { account = value }
    func accountIdentity() -> String? { available ? account : nil }
    func setAvailable(_ value: Bool) { available = value }
    /// The create failure lands after iCloud saved the key record, as a lost response does.
    var createLandsBeforeFailure = false
    func setFailCreate(_ value: Bool, landing: Bool = false) {
        failCreate = value
        createLandsBeforeFailure = landing
    }
    func accountAvailable() -> Bool { available }
    func keyRecord(spaceID: SpaceID) -> NativeSyncKeyRecord? { key }
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) throws {
        guard !failCreate || createLandsBeforeFailure else { throw NativeSyncError.transport }
        guard key == nil else { throw NativeSyncError.alreadyEnabled }
        key = record
        hasZone = true
        if failCreate { throw NativeSyncError.transport }
    }
    func upload(_ values: [NativeSyncEnvelope], spaceID: SpaceID) async -> Set<UUID> {
        await onUpload?()
        guard hasZone else { return [] }
        for value in values {
            change += 1
            // As iCloud does: the account signed in now writes the record; the first writer stays its creator.
            let creator = envelopes[value.header.objectID]?.envelope.creator ?? account
            let written =
                (try? NativeSyncEnvelope(header: value.header, sealed: value.sealed, creator: creator, writer: account))
                ?? value
            envelopes[value.header.objectID] = (written, change)
        }
        return Set(values.map(\.header.objectID))
    }
    func fetch(spaceID: SpaceID, after token: Data?) throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
        guard hasZone else { throw NativeSyncError.cloudCopyRemoved }
        let since = token.flatMap { String(bytes: $0, encoding: .utf8) }.flatMap { Int($0) } ?? 0
        let changed = envelopes.values.filter { $0.change > since }.sorted { $0.change < $1.change }.map(\.envelope)
        return (changed, Data(String(change).utf8))
    }
    /// Command records only; device records are not records of the book.
    var count: Int { envelopes.values.count { $0.envelope.header.format == NativeSyncHeader.format } }
    /// Flips one ciphertext byte, as a damaged or forged record would.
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
    private var keys: [SpaceID: (NativeSyncKey, NativeSyncRecoveryKit)] = [:]
    func key(spaceID: SpaceID) -> NativeSyncKey? { keys[spaceID]?.0 }
    func kit(spaceID: SpaceID) -> NativeSyncRecoveryKit? { keys[spaceID]?.1 }
    func save(_ key: NativeSyncKey, kit: NativeSyncRecoveryKit) { keys[kit.spaceID] = (key, kit) }
    private var epochs: [SpaceID: [Int: NativeSyncKey]] = [:]
    func epochKeys(spaceID: SpaceID) -> [Int: NativeSyncKey] { epochs[spaceID] ?? [:] }
    func saveEpochKey(_ key: NativeSyncKey, epoch: Int, spaceID: SpaceID) throws {
        if failsNextEpochSave {
            failsNextEpochSave = false
            throw NativeSyncError.transport
        }
        epochs[spaceID, default: [:]][epoch] = key
    }
    private var failsNextEpochSave = false
    /// The next save of an epoch key fails, as a Keychain write can.
    func failNextEpochSave() { failsNextEpochSave = true }
    func remove(spaceID: SpaceID) {
        keys[spaceID] = nil
        epochs[spaceID] = nil
    }
}

/// One device: its own ledger store, sync state, and keys, on a shared test cloud.
struct NativeSyncTestDevice {
    let ledger: SwiftDataLedgerRepository
    let engine: NativeSyncEngine
    let space: SpaceID
    let deviceID = UUID()
    let directory: URL
    let keys = NativeSyncTestKeys()
    /// The sync state of this device on disk, as the sharing service writes it on a share-link join.
    var state: NativeSyncStateDisk { NativeSyncStateDisk(root: directory) }

    init(
        space: SpaceID, cloud: NativeSyncTestCloud, name: String = "Synthetic device", participant: String? = nil
    ) throws {
        self.space = space
        directory = FileManager.default.temporaryDirectory.appending(path: "sync-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        ledger = try SwiftDataLedgerRepository(
            storeURL: directory.appending(path: "ledger.sqlite"), spaceID: space,
            localOwner: LocalIdentity(displayName: "Synthetic device owner"))
        engine = NativeSyncEngine(
            spaceID: space,
            services: .init(
                ledger: ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: keys,
                state: NativeSyncStateDisk(root: directory),
                device: .init(id: deviceID, name: name, participant: { participant })))
    }

    func book() async throws -> LedgerBook { try await ledger.read(spaceID: space).ledger }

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

/// Synthetic records: one EUR account and expenses from it.
struct NativeSyncRecords {
    let space = SpaceID()
    let start = Date(timeIntervalSince1970: 1_790_208_000)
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

    /// The same record with another note, expected at its current revision.
    func edit(_ event: LedgerEvent, note: String) throws -> (LedgerEvent, [ExpectedLedgerRevision]) {
        let edited = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(
                components: event.components, movements: event.movements, annotations: .init(note: note)))
        return (edited, [.init(target: .event(.init(spaceID: space, id: event.id)), revision: event.metadata.revision)])
    }
}
