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
    static let batchBytes = 1_000_000

    let queue: NativeSyncSpaceQueue

    let now: @Sendable () -> Date

    public init(spaceID: SpaceID, services: Services, now: @escaping @Sendable () -> Date) {
        self.spaceID = spaceID
        self.services = services
        self.now = now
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
            try await remember(generation: existing.generation, account: account)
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
        try await remember(generation: record.generation, account: account)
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
        if try await services.keys.vault(spaceID: spaceID)?.stop != nil { throw NativeSyncError.stopStored }
        try await joinedCopy(kit, account: account)
    }

    public func disable() async throws {
        if try await services.keys.pendingRemoval(spaceID: spaceID) != nil {
            try await queue.run { try await self.stoppedDuringRemoval() }
        } else {
            try await queue.stop { try await self.stoppedDuringRemoval() }
        }
    }

    func stopped() async throws {
        try await services.related?.clearAnchors()
        try await services.keys.remove(spaceID: spaceID)
        try await services.state.remove(spaceID: spaceID, deletingBook: false)
    }

    @concurrent public nonisolated func codes(of kit: NativeSyncRecoveryKit) async throws -> NativeSyncKitCodes {
        .init(kitCode: try services.crypto.kitCode(of: kit), copyCheck: try services.crypto.copyCheck(of: kit))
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
        var notices = state.notices
        if try await services.keys.vault(spaceID: spaceID)?.listFull == true { notices.insert(.listFull) }
        if state.devices.count(where: { $0.listed || $0.recordDeleted }) > NativeSyncVault.listLimit {
            notices.insert(.manyDevices)
        }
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
            }, notices: notices)
    }

    public func sync(at instant: Date? = nil, relatedChoice: NativeRelatedChoice? = nil) async throws
        -> NativeSyncStatus
    {
        try await queue.run(allowingStop: true) {
            try await self.synced(at: instant ?? self.now(), choice: relatedChoice)
        }
    }

    func synced(at instant: Date, choice: NativeRelatedChoice?) async throws -> NativeSyncStatus {
        if let early = try await settledBeforeSync() { return early }
        guard var state = try await services.state.read(spaceID: spaceID) else { return .off }
        if try await services.keys.vault(spaceID: spaceID)?.stop != nil { throw NativeSyncError.stopStored }
        if let id = services.device.id { state.deviceID = id }
        if let copy = try await services.keys.vault(spaceID: spaceID)?.lastCopy, state.salt != copy.salt {
            state = freshState(salt: copy.salt)
            try await saveWhileEnabled(state)
        }
        try await requireAccount()
        state = try await checkedCopy(state)
        try await saveWhileEnabled(state)
        let canUpload = try await services.access?.prepareSync(spaceID: spaceID, at: instant) ?? true
        state = try await downloadWithSnapshot(state, ring: try await keyRing())
        try await Task { [state] in try await self.saveWhileEnabled(state) }.value
        let ring = try await keyRing()
        if canUpload { state = try await upload(state, ring: ring) }
        try await exchangeRelated(ring: ring, salt: state.salt, canWriteBook: canUpload, choice: choice)
        state.lastSync = instant
        if canUpload {
            try await requireEnabled()
            state = try await announce(state, ring: ring, at: instant)
        }
        try await saveWhileEnabled(state)
        return try await status()
    }

}

extension NativeSyncEngine {
    func ledger() throws -> any NativeSyncLedger {
        guard let ledger = services.ledger else { throw DomainValidationError.invalidState("sync without a book") }
        return ledger
    }

    func keyRing() async throws -> [Int: NativeSyncKey] {
        guard let key = try await services.keys.key(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        return try await services.keys.epochKeys(spaceID: spaceID).merging([1: key]) { current, _ in current }
    }

    private func settledBeforeSync() async throws -> NativeSyncStatus? {
        if try await services.state.read(spaceID: spaceID) == nil {
            try await settleRemoval()
            if try await services.keys.vault(spaceID: spaceID)?.turningOn == true {
                _ = try await completedTurnOn(account: try await ownerAccount())
            }
        }
        guard try await services.state.read(spaceID: spaceID) != nil else { return .off }
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID) {
            guard pending.confirmed else { return try await status() }
            try await resumeRemoval()
        }
        return nil
    }

    private func exchangeRelated(
        ring: [Int: NativeSyncKey], salt: Data?, canWriteBook: Bool, choice: NativeRelatedChoice?
    ) async throws {
        guard let related = services.related else { return }
        guard let account = try await services.transport.accountIdentity() else {
            throw NativeSyncError.accountUnavailable
        }
        try await requireEnabled()
        try await related.exchange(keys: ring, salt: salt, account: account, canWriteBook: canWriteBook, choice: choice)
    }

    fileprivate func restore(_ previous: NativeSyncVault?, grantMade: Bool) async {
        do {
            if var previous {
                previous.follow(try await services.keys.vault(spaceID: spaceID))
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

    func ownerAccount() async throws -> String {
        try await requireAccount()
        guard let account = try await services.transport.accountIdentity() else {
            throw NativeSyncError.accountUnavailable
        }
        return account
    }

    func requireAccount() async throws {
        guard try await services.transport.accountAvailable() else { throw NativeSyncError.accountUnavailable }
    }

    func storeStop(_ reason: NativeSyncStop.Reason) async throws {
        guard var vault = try await services.keys.vault(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        vault.storeStop(reason, at: now())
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
