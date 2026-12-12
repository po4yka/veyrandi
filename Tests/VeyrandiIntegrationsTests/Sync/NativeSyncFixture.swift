import Foundation
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence

@testable import VeyrandiIntegrations

actor NativeSyncTestCloud: NativeSyncTransport {
    struct Zone {
        var key: NativeSyncZoneKeyRecord?
        var grants: [String: NativeSyncGrant] = [:]
    }

    private(set) var key: NativeSyncKeyRecord?
    private(set) var phase: NativeSyncPhase?
    private var version = 0
    private(set) var zones: [Data: Zone] = [:]
    private var dataSalt: Data?
    private var buckets: [Data: [UUID: (envelope: NativeSyncEnvelope, change: Int)]] = [:]
    private var envelopes: [UUID: (envelope: NativeSyncEnvelope, change: Int)] {
        get { buckets[bucket(nil)] ?? [:] }
        set { buckets[bucket(nil)] = newValue }
    }
    private func bucket(_ salt: Data?) -> Data { salt ?? dataSalt ?? Data() }
    private func holds(_ salt: Data?) -> Bool { salt.map { zones[$0] != nil } ?? hasZone }
    private var replaceInterference = 0
    private(set) var replaceCalls = 0
    func interfereWithReplace(_ times: Int) { replaceInterference = times }
    private(set) var change = 0
    func setRecoveryRecord(_ record: NativeSyncKeyRecord?, phase: NativeSyncPhase = .active) {
        key = record
        self.phase = record == nil ? nil : phase
        version += 1
    }
    var available = true
    var failCreate = false
    var failMakeZone = false
    private var zoneKeyFailures = 0
    private var zoneKeyLands = false
    func failZoneKeyWrites(_ times: Int, landing: Bool = false) {
        zoneKeyFailures = times
        zoneKeyLands = landing
    }
    private var zoneDeleteFailures = 0
    func failZoneDeletes(_ times: Int) { zoneDeleteFailures = times }
    private var keyChanges = 0
    func changeKeyRecordBeforeSaves(_ times: Int) { keyChanges = times }
    func count(salt: Data) -> Int {
        (buckets[salt] ?? [:]).values.count { $0.envelope.header.format == NativeSyncHeader.format }
    }
    func setFailMakeZone(_ value: Bool) { failMakeZone = value }

    private var unzoned = false
    func removeDataZone() {
        if let dataSalt { zones[dataSalt] = nil } else { unzoned = true }
        envelopes.removeAll()
    }
    var hasZone: Bool { dataSalt.map { zones[$0] != nil } ?? !unzoned }
    func setZone(_ salt: Data, key: NativeSyncZoneKeyRecord?) { zones[salt] = Zone(key: key) }
    func restore(_ record: NativeSyncKeyRecord, zone: NativeSyncZoneKeyRecord? = nil) {
        setRecoveryRecord(record)
        zones[record.salt] = Zone(key: zone)
        dataSalt = record.salt
    }
    func setGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data) {
        zones[salt]?.grants[syncID.grantName] = grant
    }
    func removeGrant(for syncID: NativeSyncID, salt: Data) { zones[salt]?.grants[syncID.grantName] = nil }
    func removeZoneKey(salt: Data) { zones[salt]?.key = nil }
    private var damagedKeyRecord = false
    func damageKeyRecord(_ value: Bool) { damagedKeyRecord = value }
    private(set) var damagedZones: Set<Data> = []
    func damageZone(salt: Data) { damagedZones.insert(salt) }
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
        guard let current = key, current.generation == target.generation else { return }
        if deleteFailures.isEmpty || deleteLandsBeforeFailure {
            zones[current.salt] = nil
            key = nil
            phase = .retired
            version += 1
            buckets[current.salt] = nil
        }
        if !deleteFailures.isEmpty { throw deleteFailures.removeFirst() }
    }
    func removeCurrentCopy(spaceID: SpaceID) async throws {
        guard let key else { throw NativeSyncError.notEnabled }
        try await deleteCloudCopy(spaceID: spaceID, target: .init(account: account, generation: key.generation))
    }
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) throws -> Bool {
        if let holdsFailure { throw holdsFailure }
        let generation = dataSalt.map { NativeSyncKeyRecord(salt: $0, sealed: Data()).generation }
        return (hasZone && generation == target.generation)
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
    func accountKeyRecord(spaceID: SpaceID) throws -> NativeSyncAccountRecord? {
        if damagedKeyRecord { throw NativeSyncError.damaged }
        return phase.map { .init(key: key, phase: $0, version: Data(String(version).utf8)) }
    }
    func saveAccountKeyRecord(
        _ record: NativeSyncKeyRecord, phase next: NativeSyncPhase, over read: NativeSyncAccountRecord?,
        spaceID: SpaceID
    ) throws {
        let preparing = next == .preparing
        if keyChanges > 0 {
            keyChanges -= 1
            version += 1
            throw NativeSyncError.keyRecordChanged
        }
        guard !preparing || !failCreate || createLandsBeforeFailure else { throw NativeSyncError.transport }
        guard read?.version == phase.map({ _ in Data(String(version).utf8) }) else {
            throw NativeSyncError.keyRecordChanged
        }
        key = record
        phase = next
        version += 1
        if preparing && failCreate { throw NativeSyncError.transport }
    }
    func zoneSalts(spaceID: SpaceID) -> [Data] { Array(zones.keys) }
    func makeZone(salt: Data, spaceID: SpaceID) throws {
        if failMakeZone { throw NativeSyncError.transport }
        if zones[salt] == nil {
            zones[salt] = Zone()
            buckets[salt] = [:]
        }
        dataSalt = salt
    }
    func zoneKeyRecord(salt: Data, spaceID: SpaceID) -> NativeSyncZoneRead {
        guard let zone = zones[salt] else { return .noZone }
        return zone.key.map(NativeSyncZoneRead.record) ?? .noRecord
    }
    func writeZoneKeyRecord(_ record: NativeSyncZoneKeyRecord, spaceID: SpaceID) throws {
        guard zones[record.salt] != nil else { throw NativeSyncError.cloudCopyRemoved }
        guard zones[record.salt]?.key == nil else { throw NativeSyncError.keyRecordChanged }
        if zoneKeyFailures > 0 {
            zoneKeyFailures -= 1
            if zoneKeyLands { zones[record.salt]?.key = record }
            throw NativeSyncError.transport
        }
        zones[record.salt]?.key = record
    }
    func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) -> NativeSyncGrant? {
        zones[salt]?.grants[syncID.grantName]
    }
    func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) throws {
        guard zones[salt] != nil else { throw NativeSyncError.cloudCopyRemoved }
        zones[salt]?.grants[syncID.grantName] = grant
    }
    func deleteZones(salts: [Data], spaceID: SpaceID) throws {
        if zoneDeleteFailures > 0 {
            zoneDeleteFailures -= 1
            throw NativeSyncError.transport
        }
        for salt in salts {
            zones[salt] = nil
            buckets[salt] = nil
        }
    }
    private var omitCommand = false
    func omitNextCommandAcknowledgement() { omitCommand = true }

    func upload(_ values: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) async throws -> NativeSyncUpload {
        await onUpload?()
        guard holds(salt) else { throw NativeSyncError.cloudCopyRemoved }
        var written: Set<UUID> = []
        var changed: Set<UUID> = []
        for value in values {
            let id = value.header.objectID
            if omitCommand, value.header.format == NativeSyncHeader.format {
                omitCommand = false
                continue
            }
            if value.header.format == NativeSyncHeader.format, buckets[bucket(salt)]?[id] != nil {
                changed.insert(id)
                continue
            }
            try write(value, salt: salt)
            written.insert(id)
        }
        return .init(written: written, changed: changed)
    }
    func write(_ value: NativeSyncEnvelope, salt: Data?) throws {
        change += 1
        let creator = buckets[bucket(salt)]?[value.header.objectID]?.envelope.creator ?? account
        let written = try NativeSyncEnvelope(
            header: value.header, sealed: value.sealed, creator: creator, writer: account)
        buckets[bucket(salt), default: [:]][value.header.objectID] = (written, change)
    }
    func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) -> NativeSyncStored? {
        buckets[bucket(salt)]?[objectID].map { .init(envelope: $0.envelope, version: Data(String($0.change).utf8)) }
    }
    func replace(_ value: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID) throws
        -> Bool
    {
        replaceCalls += 1
        if replaceInterference > 0 {
            replaceInterference -= 1
            change += 1
            if let current = buckets[bucket(salt)]?[value.header.objectID] {
                buckets[bucket(salt)]?[value.header.objectID] = (current.envelope, change)
            }
            return false
        }
        guard self.stored(value.header.objectID, salt: salt, spaceID: spaceID)?.version == stored?.version else {
            return false
        }
        try write(value, salt: salt)
        return true
    }
    private var deletions: [UUID: Int] = [:]
    func deleteRecord(_ object: UUID, salt: Data? = nil) {
        guard buckets[bucket(salt)]?.removeValue(forKey: object) != nil else { return }
        change += 1
        deletions[object] = change
    }
    func fetch(
        salt: Data?, spaceID: SpaceID, after token: Data?
    ) async throws -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?) {
        await onFetch?()
        guard holds(salt) else { throw NativeSyncError.cloudCopyRemoved }
        let stored = buckets[bucket(salt)] ?? [:]
        let since = token.flatMap { String(bytes: $0, encoding: .utf8) }.flatMap { Int($0) } ?? 0
        let changed = stored.values.filter { $0.change > since }.sorted { $0.change < $1.change }.map(\.envelope)
        let deleted = Set(deletions.filter { $0.value > since && stored[$0.key] == nil }.keys)
        return (changed, deleted, Data(String(change).utf8))
    }
    func fetch(spaceID: SpaceID, after token: Data?) async throws
        -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
    {
        try await fetch(salt: nil, spaceID: spaceID, after: token)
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

protocol NativeSyncCloudForwarding: NativeSyncTransport {
    var forwarded: NativeSyncTestCloud { get }
}

extension NativeSyncCloudForwarding {
    func accountKeyRecord(spaceID: SpaceID) async throws -> NativeSyncAccountRecord? {
        try await forwarded.accountKeyRecord(spaceID: spaceID)
    }
    func saveAccountKeyRecord(
        _ key: NativeSyncKeyRecord, phase: NativeSyncPhase, over read: NativeSyncAccountRecord?, spaceID: SpaceID
    ) async throws { try await forwarded.saveAccountKeyRecord(key, phase: phase, over: read, spaceID: spaceID) }
    func zoneSalts(spaceID: SpaceID) async throws -> [Data] { await forwarded.zoneSalts(spaceID: spaceID) }
    func makeZone(salt: Data, spaceID: SpaceID) async throws {
        try await forwarded.makeZone(salt: salt, spaceID: spaceID)
    }
    func zoneKeyRecord(salt: Data, spaceID: SpaceID) async throws -> NativeSyncZoneRead {
        if await forwarded.damagedZones.contains(salt) { throw NativeSyncError.damaged }
        return await forwarded.zoneKeyRecord(salt: salt, spaceID: spaceID)
    }
    func writeZoneKeyRecord(_ record: NativeSyncZoneKeyRecord, spaceID: SpaceID) async throws {
        try await forwarded.writeZoneKeyRecord(record, spaceID: spaceID)
    }
    func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) async throws -> NativeSyncGrant? {
        if await forwarded.damagedZones.contains(salt) { throw NativeSyncError.damaged }
        return await forwarded.grant(for: syncID, salt: salt, spaceID: spaceID)
    }
    func deleteZones(salts: [Data], spaceID: SpaceID) async throws {
        try await forwarded.deleteZones(salts: salts, spaceID: spaceID)
    }
    func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) async throws {
        try await forwarded.writeGrant(grant, for: syncID, salt: salt, spaceID: spaceID)
    }
    func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) async throws -> NativeSyncStored? {
        await forwarded.stored(objectID, salt: salt, spaceID: spaceID)
    }
    func replace(_ envelope: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID)
        async throws -> Bool
    { try await forwarded.replace(envelope, over: stored, salt: salt, spaceID: spaceID) }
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
        vaults[vault.spaceID] = try vault.written(over: vaults[vault.spaceID])
    }
    func removeVault(spaceID: SpaceID) { vaults[spaceID] = nil }
    func grantKey(spaceID: SpaceID) -> NativeSyncGrantKey? { grants[spaceID] }
    func saveGrantKey(_ key: NativeSyncGrantKey, spaceID: SpaceID) { grants[spaceID] = key }
    func removeGrantKey(spaceID: SpaceID) { grants[spaceID] = nil }
    private var removals: [SpaceID: NativeSyncPendingRemoval] = [:]
    func pendingRemoval(spaceID: SpaceID) -> NativeSyncPendingRemoval? { removals[spaceID] }
    func savePendingRemoval(_ removal: NativeSyncPendingRemoval, spaceID: SpaceID) { removals[spaceID] = removal }
    func removePendingRemoval(spaceID: SpaceID) { removals[spaceID] = nil }
    func failNextEpochSave() { failsNextWrite = true }
}

struct NativeSyncTestDevice {
    let owner: LocalIdentity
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
        owner = try LocalIdentity(displayName: "Synthetic device owner")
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
                device: .init(id: deviceID, name: name, participant: { participant })), now: Date.init)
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
        var salt: Data?
    }

    private var objects: [RecordID: (NativeRelatedVersion, Data)] = [:]
    private var downloads: [RecordID: Int] = [:]
    private var stopDeletion = false
    private var nextFailedObject: NativeRelatedObject?
    private var missingVersion: RecordID?
    func interruptNextBlobRemoval() { stopDeletion = true }
    func refuseNextWrite(_ object: NativeRelatedObject) { nextFailedObject = object }
    func loseNextLookup(of record: RecordID) { missingVersion = record }

    func ciphertext(_ id: RecordID) -> Data? { objects[id]?.1 }
    func downloadCount(_ id: RecordID) -> Int { downloads[id, default: 0] }

    func version(_ id: RecordID) throws -> NativeRelatedVersion? {
        if missingVersion == id {
            missingVersion = nil
            throw NativeSyncError.cloudCopyRemoved
        }
        return objects[id]?.0
    }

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
        if nextFailedObject == id.object {
            nextFailedObject = nil
            throw NativeSyncError.transport
        }
        guard objects[id]?.0.tag == tag else { throw NativeSyncError.operationConflict }
        let version = NativeRelatedVersion(tag: UUID().uuidString, epoch: epoch)
        objects[id] = (version, data)
        return version
    }
}

struct NativeRelatedTestTransport: NativeRelatedTransport {
    let storage: NativeRelatedTestStorage
    let account: String
    var separatesCopies = false
    var salt: Data?

    func scoped(to salt: Data?) -> any NativeRelatedTransport {
        Self(storage: storage, account: account, separatesCopies: separatesCopies, salt: separatesCopies ? salt : nil)
    }

    func id(_ object: NativeRelatedObject, _ space: SpaceID) -> NativeRelatedTestStorage.RecordID {
        .init(object: object, space: space, account: object.personal ? account : nil, salt: salt)
    }

    func version(_ object: NativeRelatedObject, in space: SpaceID) async throws -> NativeRelatedVersion? {
        try await storage.version(id(object, space))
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
