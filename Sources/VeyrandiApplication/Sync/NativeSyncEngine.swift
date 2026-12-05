public import Foundation
public import VeyrandiCore

public actor NativeSyncEngine {
    public struct Services: Sendable {
        let ledger: (any NativeSyncLedger)?
        let transport: any NativeSyncTransport
        let crypto: any NativeSyncCrypto
        let keys: any NativeSyncKeyStore
        let related: (any NativeRelatedSync)?
        let state: any NativeSyncStateStore
        let access: (any NativeSyncAccessPreparing)?
        let device: NativeSyncDeviceIdentity

        public init(
            ledger: (any NativeSyncLedger)?, transport: any NativeSyncTransport, crypto: any NativeSyncCrypto,
            keys: any NativeSyncKeyStore, state: any NativeSyncStateStore,
            related: (any NativeRelatedSync)? = nil,
            access: (any NativeSyncAccessPreparing)? = nil, device: NativeSyncDeviceIdentity = .init()
        ) {
            self.device = device
            self.ledger = ledger
            self.transport = transport
            self.crypto = crypto
            self.keys = keys
            self.related = related
            self.state = state
            self.access = access
        }
    }

    public nonisolated let spaceID: SpaceID
    let services: Services
    static let batchSize = 100
    static let keySaveLimit = 3
    static let keyWaitLimit = 3
    private static let batchBytes = 1_000_000

    let queue: NativeSyncSpaceQueue

    public init(spaceID: SpaceID, services: Services) {
        self.spaceID = spaceID
        self.services = services
        queue = .forSpace(spaceID, device: services.device.id)
    }

    public func enable() async throws -> NativeSyncRecoveryKit { try await queue.run { try await self.enabled() } }

    private func enabled() async throws -> NativeSyncRecoveryKit {
        let account = try await ownerAccount()
        try await settleRemoval()
        try await ledger().requireRebuildable(spaceID: spaceID)
        let previous = try await services.keys.vault(spaceID: spaceID)
        guard previous?.stop == nil else { throw NativeSyncError.stopStored }
        if let kit = try await completedTurnOn(account: account) { return kit }
        var read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        if let existing = read?.activeKey, let kit = try await services.keys.kit(spaceID: spaceID),
            let key = try await services.keys.key(spaceID: spaceID),
            opens(existing, kit: kit, to: key)
        {
            try await remember(existing, account: account)
            let state = try await services.state.read(spaceID: spaceID) ?? freshState(salt: existing.salt)
            try await services.state.save(state, spaceID: spaceID)
            await announceNow()
            return kit
        }
        guard try await openCopies().isEmpty else { throw NativeSyncError.alreadyEnabled }
        let grantMade = try await services.keys.grantKey(spaceID: spaceID) == nil
        let key = try services.crypto.newKey()
        let kit = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let record = try services.crypto.seal(key, epoch: 1, with: kit)
        let zone = try newZoneRecord(key: key, kit: kit, salt: record.salt, vault: previous)
        try await enter(zone, key: key, kit: kit, turnOn: record)
        for attempt in 1...Self.keySaveLimit {
            do {
                try await services.transport.saveAccountKeyRecord(
                    record, phase: .preparing, over: read, spaceID: spaceID)
                break
            } catch NativeSyncError.keyRecordChanged {
                read = try await services.transport.accountKeyRecord(spaceID: spaceID)
                let open = try await openCopies()
                guard attempt < Self.keySaveLimit, open.isEmpty else {
                    await restore(previous, grantMade: grantMade)
                    throw open.isEmpty ? NativeSyncError.keyRecordChanged : NativeSyncError.alreadyEnabled
                }
            }
        }
        try await finishTurnOn(record, zone: zone)
        try await remember(record, account: account)
        try await services.state.save(freshState(salt: record.salt), spaceID: spaceID)
        await announceNow()
        return kit
    }

    public func join(_ kit: NativeSyncRecoveryKit, newBook: Bool = false) async throws {
        try await queue.run { try await self.joined(kit, newBook: newBook) }
    }

    private func joined(_ kit: NativeSyncRecoveryKit, newBook: Bool) async throws {
        guard kit.spaceID == spaceID else { throw NativeSyncError.otherBook }
        let account = try await ownerAccount()
        try await settleRemoval()
        if !newBook { try await ledger().requireRebuildable(spaceID: spaceID) }
        guard let record = try await services.transport.accountKeyRecord(spaceID: spaceID)?.activeKey,
            let zone = try await services.transport.zoneKeyRecord(salt: record.salt, spaceID: spaceID).record
        else { throw NativeSyncError.notEnabled }
        let vault = try await services.keys.vault(spaceID: spaceID)
        if vault?.stop != nil { throw NativeSyncError.stopStored }
        let key = try services.crypto.openZone(zone, with: kit)
        guard try services.crypto.open(record, epoch: 1, with: kit) == key else { throw NativeSyncError.keyReplaced }
        if let vault, vault.held(kitMark: services.crypto.kitMark(of: kit)),
            vault.lastCopy.map({ $0.zoneRecord != zone }) ?? true
        {
            throw NativeSyncError.heldKit
        }
        try await enter(zone, key: key, kit: kit)
        try await remember(record, account: account)
        try await services.state.save(freshState(salt: record.salt), spaceID: spaceID)
        await announceNow()
    }

    public func disable() async throws {
        try await queue.run {
            do {
                try await self.settleRemoval()
            } catch NativeSyncError.removalNotDone {
                try await self.stopped()
                throw NativeSyncError.removalNotDone
            }
            try await self.stopped()
        }
    }

    func stopped() async throws {
        try await services.related?.clearAnchors()
        try await services.keys.remove(spaceID: spaceID)
        try await services.state.remove(spaceID: spaceID, deletingBook: false)
    }

    public func recoveryKit() async throws -> NativeSyncRecoveryKit? {
        guard try await services.state.read(spaceID: spaceID) != nil else { return nil }
        return try await services.keys.kit(spaceID: spaceID)
    }

    public func status() async throws -> NativeSyncStatus {
        guard let state = try await services.state.read(spaceID: spaceID) else { return .off }
        let local = try await ledger().journalEvents(spaceID: spaceID)
        let waiting = local.filter { !state.uploaded.contains($0.operationID) }
        let ownID = try await services.keys.grantKey(spaceID: spaceID)?.syncID.recordID
        let own = state.devices.first { $0.id == ownID }?.account
        return .init(
            enabled: true, waitingEvents: waiting.reduce(into: []) { $0.formUnion($1.events) },
            waitingCommands: waiting.count,
            conflicts: state.conflicts.filter { !state.dismissed.contains($0.operationID) }, lastSync: state.lastSync,
            damaged: state.unreadable.count, contested: state.contested.count,
            devices: state.devices.filter { $0.listed && $0.account == own }
                .sorted { ($0.id == ownID ? 0 : 1, $0.name) < ($1.id == ownID ? 0 : 1, $1.name) },
            deviceID: ownID,
            authors: state.devices.reduce(into: [:]) { authors, device in
                if let participant = device.participant, let owner = device.owner,
                    state.holder(of: device.author) == owner
                {
                    authors[device.author] = participant
                }
            })
    }

    public func sync(at instant: Date = Date(), relatedChoice: NativeRelatedChoice? = nil) async throws
        -> NativeSyncStatus
    {
        try await queue.run { try await self.synced(at: instant, choice: relatedChoice) }
    }

    func synced(at instant: Date, choice: NativeRelatedChoice?) async throws -> NativeSyncStatus {
        if try await services.state.read(spaceID: spaceID) == nil {
            try await settleRemoval()
            if try await services.keys.vault(spaceID: spaceID)?.turnOn != nil {
                _ = try await completedTurnOn(account: try await ownerAccount())
            }
        }
        guard try await services.state.read(spaceID: spaceID) != nil else { return .off }
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID) {
            guard pending.confirmed else { return try await status() }
            try await resumeRemoval()
        }
        guard var state = try await services.state.read(spaceID: spaceID) else { return .off }
        if try await services.keys.vault(spaceID: spaceID)?.stop != nil { throw NativeSyncError.stopStored }
        if let id = services.device.id { state.deviceID = id }
        if let copy = try await services.keys.vault(spaceID: spaceID)?.lastCopy, state.salt != copy.salt {
            state = freshState(salt: copy.salt)
            try await saveWhileEnabled(state)
        }
        try await requireAccount()
        try await requireCurrentKey()
        let canUpload = try await services.access?.prepareSync(spaceID: spaceID, at: instant) ?? true
        state = try await downloadWithSnapshot(state, ring: try await keyRing())
        try await Task { [state] in try await self.saveWhileEnabled(state) }.value
        let ring = try await keyRing()
        if canUpload { state = try await upload(state, ring: ring) }
        if let related = services.related {
            guard let account = try await services.transport.accountIdentity() else {
                throw NativeSyncError.accountUnavailable
            }
            try await requireEnabled()
            try await related.exchange(keys: ring, account: account, canWriteBook: canUpload, choice: choice)
        }
        state.lastSync = instant
        if canUpload {
            try await requireEnabled()
            state = try await announce(state, ring: ring, at: instant)
        }
        try await saveWhileEnabled(state)
        return try await status()
    }

    func ledger() throws -> any NativeSyncLedger {
        guard let ledger = services.ledger else { throw DomainValidationError.invalidState("sync without a book") }
        return ledger
    }

    func keyRing() async throws -> [Int: NativeSyncKey] {
        guard let key = try await services.keys.key(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        return try await services.keys.epochKeys(spaceID: spaceID).merging([1: key]) { current, _ in current }
    }

}

extension NativeSyncEngine {
    fileprivate func restore(_ previous: NativeSyncVault?, grantMade: Bool) async {
        do {
            if var previous {
                previous.counter = try await services.keys.vault(spaceID: spaceID)?.counter ?? 0
                try await services.keys.write(previous)
            } else {
                try await services.keys.removeVault(spaceID: spaceID)
            }
            if grantMade { try await services.keys.removeGrantKey(spaceID: spaceID) }
        } catch {
            NativeFailureLog.record("Sync key cleanup", error)
        }
    }

    public func startAgain() async throws { try await queue.run { try await self.startedAgain() } }

    private func startedAgain() async throws {
        guard try await services.state.read(spaceID: spaceID) == nil else { throw NativeSyncError.alreadyEnabled }
        try await services.keys.removeVault(spaceID: spaceID)
        try await services.keys.removeGrantKey(spaceID: spaceID)
    }

    private func ownerAccount() async throws -> String {
        try await requireAccount()
        guard let account = try await services.transport.accountIdentity() else {
            throw NativeSyncError.accountUnavailable
        }
        return account
    }

    func enter(
        _ zone: NativeSyncZoneKeyRecord, key: NativeSyncKey, kit: NativeSyncRecoveryKit,
        turnOn: NativeSyncKeyRecord? = nil
    ) async throws {
        if try await services.keys.grantKey(spaceID: spaceID) == nil {
            try await services.keys.saveGrantKey(try services.crypto.newGrantKey(), spaceID: spaceID)
        }
        let carried =
            try zone.carried.isEmpty ? [] : services.crypto.openCarried(zone.carried, salt: zone.salt, with: kit)
        var vault = try await services.keys.vault(spaceID: spaceID) ?? NativeSyncVault(spaceID: spaceID)
        let complete = vault.enter(
            .init(
                salt: zone.salt, sealed: zone.sealed, parents: zone.parents, entered: Date(),
                parentKey: try services.crypto.parentKey(of: kit, salt: zone.salt),
                carried: carried,
                sealedCarried: zone.carried),
            key: key, kit: kit, kitMark: services.crypto.kitMark(of: kit))
        vault.turnOn = turnOn.map(NativeSyncTurnOnMark.init)
        if !complete { NativeFailureLog.record("Sync item", NativeSyncError.storageFull) }
        try await services.keys.write(vault)
    }

    func newZoneRecord(
        key: NativeSyncKey, kit: NativeSyncRecoveryKit, salt: Data, vault: NativeSyncVault?
    ) throws -> NativeSyncZoneKeyRecord {
        let parents = NativeSyncParentKey.parentList(
            others: [], last: vault?.lastCopy?.parentKey, left: vault?.leftCopies.compactMap(\.parentKey) ?? [],
            carriedOfLast: vault?.lastCopy?.carried ?? [], carriedOfOthers: [])
        let mark = services.crypto.kitMark(of: kit)
        let proofs = try parents.map {
            try services.crypto.parentProof($0, copySalt: salt, kitMark: mark, spaceID: spaceID)
        }
        return try services.crypto.sealZone(
            key, salt: salt, parents: proofs, carried: try services.crypto.sealCarried(parents, salt: salt, with: kit),
            with: kit)
    }

    private func finishTurnOn(_ record: NativeSyncKeyRecord, zone: NativeSyncZoneKeyRecord) async throws {
        switch try await services.transport.zoneKeyRecord(salt: zone.salt, spaceID: spaceID) {
        case .noZone:
            try await services.transport.makeZone(salt: zone.salt, spaceID: spaceID)
            try await services.transport.writeZoneKeyRecord(zone, spaceID: spaceID)
        case .noRecord: try await services.transport.writeZoneKeyRecord(zone, spaceID: spaceID)
        case .record(let written): guard written == zone else { throw NativeSyncError.keyRecordChanged }
        }
        let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        guard let read, NativeSyncTurnOnMark(record).marks(read.key) else { throw NativeSyncError.keyRecordChanged }
        if read.phase == .preparing {
            try await services.transport.saveAccountKeyRecord(record, phase: .active, over: read, spaceID: spaceID)
        }
        guard var vault = try await services.keys.vault(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        vault.turnOn = nil
        try await services.keys.write(vault)
    }

    private func completedTurnOn(account: String) async throws -> NativeSyncRecoveryKit? {
        guard var vault = try await services.keys.vault(spaceID: spaceID), let mark = vault.turnOn else { return nil }
        let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        guard let copy = vault.lastCopy, let kit = try vault.kit(), try vault.key() != nil, let read,
            read.phase != .retired, let record = read.key, mark.marks(record)
        else {
            vault.turnOn = nil
            try await services.keys.write(vault)
            return nil
        }
        try await finishTurnOn(record, zone: copy.zoneRecord)
        try await remember(record, account: account)
        if try await services.state.read(spaceID: spaceID) == nil {
            try await services.state.save(freshState(salt: record.salt), spaceID: spaceID)
        }
        await announceNow()
        return kit
    }

    private func opens(_ record: NativeSyncKeyRecord, kit: NativeSyncRecoveryKit, to key: NativeSyncKey) -> Bool {
        do { return try services.crypto.open(record, epoch: 1, with: kit) == key } catch { return false }
    }

    func openCopies() async throws -> [Data] {
        var open: [Data] = []
        for salt in try await services.transport.zoneSalts(spaceID: spaceID)
        where try await services.transport.zoneKeyRecord(salt: salt, spaceID: spaceID).record != nil {
            open.append(salt)
        }
        return open
    }

    func remember(_ record: NativeSyncKeyRecord, account: String) async throws {
        guard try await services.transport.accountIdentity() == account else {
            throw NativeSyncError.accountUnavailable
        }
        try await services.state.setCopyTarget(.init(account: account, generation: record.generation), spaceID: spaceID)
    }

    private func requireAccount() async throws {
        guard try await services.transport.accountAvailable() else { throw NativeSyncError.accountUnavailable }
    }

    private func requireCurrentKey() async throws {
        guard let key = try await services.keys.key(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        if try await services.access?.isMember(spaceID: spaceID) == true { return }
        let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        if let read, read.phase == .preparing {
            try await storeStop(.preparing)
            throw NativeSyncError.stopStored
        }
        let vault = try await services.keys.vault(spaceID: spaceID)
        if let record = read?.activeKey, let copy = vault?.lastCopy, record.salt != copy.salt {
            if vault?.leftCopies.contains(where: { $0.salt == record.salt }) == true { return }
            try await storeStop(.otherKeyRecord)
            throw NativeSyncError.stopStored
        }
        guard let record = read?.activeKey,
            try await services.transport.zoneKeyRecord(salt: record.salt, spaceID: spaceID) != .noZone
        else {
            if let target = try await services.state.copyTarget(spaceID: spaceID) {
                guard try await services.transport.accountIdentity() == target.account else {
                    throw NativeSyncError.accountUnavailable
                }
                if try await services.transport.holdsCloudCopy(
                    spaceID: spaceID, target: target, includingRecoveryKey: false)
                {
                    throw NativeSyncError.cloudRecoveryKeyUnavailable
                }
            }
            throw NativeSyncError.cloudCopyRemoved
        }
        guard let kit = try await services.keys.kit(spaceID: spaceID) else { throw NativeSyncError.keyReplaced }
        let current: NativeSyncKey
        do {
            current = try services.crypto.open(record, epoch: 1, with: kit)
        } catch {
            throw NativeSyncError.keyReplaced
        }
        guard current == key else { throw NativeSyncError.keyReplaced }
    }

    private func upload(_ current: NativeSyncState, ring: [Int: NativeSyncKey]) async throws -> NativeSyncState {
        var state = current
        guard let epoch = ring.keys.max(), let key = ring[epoch] else { throw NativeSyncError.missingKey }
        let local = try await ledger().syncCommands(spaceID: spaceID, excluding: state.uploaded).map(\.command)
        let waiting = (local + state.held).filter { !state.uploaded.contains($0.operationID) }
            .sorted(by: NativeSyncCommand.precedes)
        var batch: [NativeSyncEnvelope] = []
        for command in waiting {
            let envelope = try seal(command, key: key, epoch: epoch)
            if isFull(batch, adding: envelope) {
                state = try await send(batch, in: state)
                batch = []
            }
            batch.append(envelope)
        }
        if !batch.isEmpty { state = try await send(batch, in: state) }
        return state
    }

    private func isFull(_ batch: [NativeSyncEnvelope], adding next: NativeSyncEnvelope) -> Bool {
        guard !batch.isEmpty else { return false }
        let bytes = batch.reduce(next.sealed.count) { $0 + $1.sealed.count }
        return batch.count >= Self.batchSize || bytes > Self.batchBytes
    }

    private func send(_ batch: [NativeSyncEnvelope], in current: NativeSyncState) async throws -> NativeSyncState {
        var state = current
        try await requireEnabled()
        let result = try await put(batch, salt: state.salt, ring: try await keyRing())
        state.uploaded.formUnion(result.written)
        state.unreadable.subtract(result.written)
        state.contested.subtract(result.written)
        state.contested.formUnion(result.contested)
        try await saveWhileEnabled(state)
        return state
    }

    func put(_ batch: [NativeSyncEnvelope], salt: Data?, ring: [Int: NativeSyncKey]) async throws
        -> (written: Set<UUID>, contested: Set<UUID>)
    {
        let result = try await services.transport.upload(batch, salt: salt, spaceID: spaceID)
        var written = result.written
        var contested: Set<UUID> = []
        for envelope in batch where result.changed.contains(envelope.header.objectID) {
            let id = envelope.header.objectID
            var replaced = false
            for _ in 1...Self.keySaveLimit where !replaced {
                let stored = try await services.transport.stored(id, salt: salt, spaceID: spaceID)
                if let current = stored?.envelope, current.header.objectID == id, open(current, ring: ring) != nil {
                    replaced = true
                } else {
                    replaced = try await services.transport.replace(envelope, over: stored, salt: salt, spaceID: spaceID)
                }
            }
            if replaced { written.insert(id) } else { contested.insert(id) }
        }
        return (written, contested)
    }

    private func storeStop(_ reason: NativeSyncStop.Reason) async throws {
        guard var vault = try await services.keys.vault(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        vault.stop = .init(reason: reason, storedAt: Date())
        vault.stops += 1
        try await services.keys.write(vault)
    }

    func requireEnabled() async throws {
        guard try await services.keys.key(spaceID: spaceID) != nil else { throw NativeSyncError.missingKey }
    }

    func saveWhileEnabled(_ state: NativeSyncState) async throws {
        try await services.state.save(state, spaceID: spaceID)
        guard try await services.keys.key(spaceID: spaceID) != nil else {
            try await services.state.remove(spaceID: spaceID, deletingBook: false)
            throw NativeSyncError.missingKey
        }
    }

}
