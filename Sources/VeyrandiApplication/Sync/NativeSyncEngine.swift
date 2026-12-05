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
    private static let batchSize = 100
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
        try await ledger().requireRebuildable(spaceID: spaceID)
        let previous = try await services.keys.vault(spaceID: spaceID)
        guard previous?.stop == nil else { throw NativeSyncError.stopStored }
        if let existing = try await services.transport.keyRecord(spaceID: spaceID) {
            guard let kit = try await services.keys.kit(spaceID: spaceID) else { throw NativeSyncError.alreadyEnabled }
            let key: NativeSyncKey
            do {
                key = try services.crypto.open(existing, epoch: 1, with: kit)
            } catch {
                throw NativeSyncError.alreadyEnabled
            }
            guard try await services.keys.key(spaceID: spaceID) == key else { throw NativeSyncError.alreadyEnabled }
            try await remember(existing, account: account)
            let state = try await services.state.read(spaceID: spaceID) ?? freshState(salt: existing.salt)
            try await services.state.save(state, spaceID: spaceID)
            await announceNow()
            return kit
        }
        let grantMade = try await services.keys.grantKey(spaceID: spaceID) == nil
        let key = try services.crypto.newKey()
        let kit = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let record = try services.crypto.seal(key, epoch: 1, with: kit)
        try await enter(record, key: key, kit: kit)
        do {
            try await services.transport.createKeyRecord(record, spaceID: spaceID)
        } catch NativeSyncError.alreadyEnabled {
            await restore(previous, grantMade: grantMade)
            throw NativeSyncError.alreadyEnabled
        }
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
        if !newBook { try await ledger().requireRebuildable(spaceID: spaceID) }
        guard let record = try await services.transport.keyRecord(spaceID: spaceID) else {
            throw NativeSyncError.notEnabled
        }
        let vault = try await services.keys.vault(spaceID: spaceID)
        if vault?.stop != nil { throw NativeSyncError.stopStored }
        let key = try services.crypto.open(record, epoch: 1, with: kit)
        if let vault, vault.held(kitMark: services.crypto.kitMark(of: kit)),
            vault.lastCopy.map({ $0.salt != record.salt || $0.sealed != record.sealed }) ?? true
        {
            throw NativeSyncError.heldKit
        }
        try await enter(record, key: key, kit: kit)
        try await remember(record, account: account)
        try await services.state.save(freshState(salt: record.salt), spaceID: spaceID)
        await announceNow()
    }

    public func disable() async throws { try await stopped() }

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
            damaged: state.unreadable.count,
            devices: state.devices.filter { !$0.removed && $0.listed && $0.account == own }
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

    private func synced(at instant: Date, choice: NativeRelatedChoice?) async throws -> NativeSyncStatus {
        guard var state = try await services.state.read(spaceID: spaceID) else { return .off }
        if let id = services.device.id { state.deviceID = id }
        if let copy = try await services.keys.vault(spaceID: spaceID)?.lastCopy, state.salt != copy.salt {
            state = freshState(salt: copy.salt)
            try await saveWhileEnabled(state)
        }
        try await requireAccount()
        try await requireCurrentKey()
        let canUpload = try await services.access?.prepareSync(spaceID: spaceID, at: instant) ?? true
        if canUpload, !state.clearedRemoval {
            try await writeRemoval(of: state.deviceID, removed: false)
            state.clearedRemoval = true
            try await saveWhileEnabled(state)
        }
        state = try await downloadWithSnapshot(state, ring: try await keyRing())
        try await Task { [state] in try await self.saveWhileEnabled(state) }.value
        if state.devices.contains(where: { $0.author == state.deviceID && $0.removed }) {
            try await stopped()
            throw NativeSyncError.deviceRemoved
        }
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

    public func removeDevice(_ id: UUID, at instant: Date = Date()) async throws {
        try await queue.run { try await self.removed(id) }
    }

    private func removed(_ id: UUID) async throws {
        guard var state = try await services.state.read(spaceID: spaceID) else { return }
        let ownID = try await services.keys.grantKey(spaceID: spaceID)?.syncID.recordID
        let own = state.devices.first { $0.id == ownID }?.account
        guard id != ownID,
            let device = state.devices.first(where: { $0.id == id && !$0.removed && $0.listed && $0.account == own }),
            device.author != state.deviceID
        else { throw DomainValidationError.invalidValue("sync device") }
        try await requireAccount()
        try await requireCurrentKey()
        try await writeRemoval(of: device.author, removed: true)
        for index in state.devices.indices where state.devices[index].author == device.author {
            state.devices[index].removed = true
        }
        try await saveWhileEnabled(state)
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

    private func enter(_ record: NativeSyncKeyRecord, key: NativeSyncKey, kit: NativeSyncRecoveryKit) async throws {
        if try await services.keys.grantKey(spaceID: spaceID) == nil {
            try await services.keys.saveGrantKey(try services.crypto.newGrantKey(), spaceID: spaceID)
        }
        var vault = try await services.keys.vault(spaceID: spaceID) ?? NativeSyncVault(spaceID: spaceID)
        let complete = vault.enter(
            .init(
                salt: record.salt, sealed: record.sealed, entered: Date(),
                parentKey: try services.crypto.parentKey(of: kit, salt: record.salt)),
            key: key, kit: kit, kitMark: services.crypto.kitMark(of: kit))
        if !complete { NativeFailureLog.record("Sync item", NativeSyncError.storageFull) }
        try await services.keys.write(vault)
    }

    private func remember(_ record: NativeSyncKeyRecord, account: String) async throws {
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
        guard let record = try await services.transport.keyRecord(spaceID: spaceID) else {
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
        state.uploaded.formUnion(try await services.transport.upload(batch, spaceID: spaceID))
        try await saveWhileEnabled(state)
        return state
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
