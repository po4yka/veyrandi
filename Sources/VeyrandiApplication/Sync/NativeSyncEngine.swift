public import Foundation
public import VeyrandiCore

public actor NativeSyncEngine {
    public nonisolated let spaceID: SpaceID
    let services: NativeSyncServices
    let exchange: NativeSyncExchange
    let enrollment: NativeSyncEnrollment
    let removal: NativeSyncRemovalCoordinator
    let queue: NativeSyncSpaceQueue

    let now: @Sendable () -> Date

    public init(spaceID: SpaceID, services: NativeSyncServices, now: @escaping @Sendable () -> Date) {
        self.spaceID = spaceID
        self.services = services
        self.now = now
        exchange = .init(spaceID: spaceID, services: services, now: now)
        enrollment = .init(spaceID: spaceID, services: services, now: now)
        removal = .init(exchange: exchange, enrollment: enrollment)
        queue = .forSpace(spaceID, device: services.device.id)
    }

    public func enable() async throws -> NativeSyncRecoveryKit { try await queue.run { try await self.enabled() } }

    private func enabled() async throws -> NativeSyncRecoveryKit {
        let account = try await enrollment.ownerAccount()
        try await removal.settleRemoval()
        try await exchange.ledger().requireRebuildable(spaceID: spaceID)
        let previous = try await services.keys.vault(spaceID: spaceID)
        guard previous?.stop == nil else { throw NativeSyncError.stopStored }
        if let kit = try await completedTurnOn(account: account) { return kit }
        var read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        if let existing = read?.activeKey, let kit = try await services.keys.kit(spaceID: spaceID),
            let key = try await services.keys.key(spaceID: spaceID),
            enrollment.opens(existing, kit: kit, to: key)
        {
            try await enrollment.remember(generation: existing.generation, account: account)
            let state = try await services.state.read(spaceID: spaceID) ?? exchange.freshState(salt: existing.salt)
            try await services.state.save(state, spaceID: spaceID)
            await exchange.announceNow()
            return kit
        }
        guard try await enrollment.openCopies().isEmpty else { throw NativeSyncError.alreadyEnabled }
        let grantMade = try await services.keys.grantKey(spaceID: spaceID) == nil
        let key = try services.crypto.newKey()
        let kit = try services.crypto.newRecoveryKit(spaceID: spaceID)
        let record = try services.crypto.seal(key, epoch: 1, with: kit)
        let zone = try enrollment.newZoneRecord(key: key, kit: kit, salt: record.salt, vault: previous)
        try await enrollment.enter(zone, key: key, kit: kit, account: account, turnOn: record)
        for attempt in 1...NativeSyncServices.keySaveLimit {
            do {
                try await services.transport.saveAccountKeyRecord(
                    record, phase: .preparing, over: read, spaceID: spaceID)
                break
            } catch NativeSyncError.keyRecordChanged {
                read = try await services.transport.accountKeyRecord(spaceID: spaceID)
                let open = try await enrollment.openCopies()
                guard attempt < NativeSyncServices.keySaveLimit, open.isEmpty else {
                    await restore(previous, grantMade: grantMade)
                    throw open.isEmpty ? NativeSyncError.keyRecordChanged : NativeSyncError.alreadyEnabled
                }
            }
        }
        try await enrollment.finishTurnOn(record, zone: zone)
        try await enrollment.remember(generation: record.generation, account: account)
        try await services.state.save(exchange.freshState(salt: record.salt), spaceID: spaceID)
        await exchange.announceNow()
        return kit
    }

    public func join(_ kit: NativeSyncRecoveryKit, newBook: Bool = false) async throws {
        try await queue.run { try await self.joined(kit, newBook: newBook) }
    }

    private func joined(_ kit: NativeSyncRecoveryKit, newBook: Bool) async throws {
        guard kit.spaceID == spaceID else { throw NativeSyncError.otherBook }
        let account = try await enrollment.ownerAccount()
        try await removal.settleRemoval()
        if !newBook { try await exchange.ledger().requireRebuildable(spaceID: spaceID) }
        if try await services.keys.vault(spaceID: spaceID)?.stop != nil { throw NativeSyncError.stopStored }
        try await joinedCopy(kit, account: account)
    }

    public func disable() async throws {
        if try await services.keys.pendingRemoval(spaceID: spaceID) != nil {
            try await queue.run { try await self.removal.stoppedDuringRemoval() }
        } else {
            try await queue.stop { try await self.removal.stoppedDuringRemoval() }
        }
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
        let local = try await exchange.ledger().journalEvents(spaceID: spaceID)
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
            state = exchange.freshState(salt: copy.salt)
            try await exchange.saveWhileEnabled(state)
        }
        try await enrollment.requireAccount()
        state = try await enrollment.checkedCopy(state)
        try await exchange.saveWhileEnabled(state)
        var canUpload = try await prepareAccess(&state, at: instant)
        state = try await exchange.downloadWithSnapshot(state, ring: try await exchange.keyRing())
        try await Task { [state] in try await self.exchange.saveWhileEnabled(state) }.value
        if canUpload, let access = services.access {
            let member = try await access.isMember(spaceID: spaceID)
            if member || !state.keyWaits.isEmpty {
                canUpload = try await prepareAccess(&state, at: instant)
            }
        }
        let ring = try await exchange.keyRing()
        if canUpload { state = try await exchange.upload(state, ring: ring) }
        try await exchange.exchangeRelated(ring: ring, salt: state.salt, canWriteBook: canUpload, choice: choice)
        state.lastSync = instant
        if canUpload {
            try await exchange.requireEnabled()
            state = try await exchange.announce(state, ring: ring, at: instant)
        }
        try await exchange.saveWhileEnabled(state)
        return try await status()
    }

}

extension NativeSyncEngine {
    func completedTurnOn(account: String) async throws -> NativeSyncRecoveryKit? {
        guard var vault = try await services.keys.vault(spaceID: spaceID), vault.turningOn else { return nil }
        let read = try await services.transport.accountKeyRecord(spaceID: spaceID)
        guard let copy = vault.lastCopy, let kit = try vault.kit(), try vault.key() != nil, let read,
            read.phase != .retired, let record = read.key, vault.marksTurnOn(record)
        else {
            vault.endTurnOn()
            try await services.keys.write(vault)
            return nil
        }
        try await enrollment.finishTurnOn(record, zone: copy.zoneRecord)
        try await enrollment.remember(generation: record.generation, account: account)
        if try await services.state.read(spaceID: spaceID) == nil {
            try await services.state.save(exchange.freshState(salt: record.salt), spaceID: spaceID)
        }
        await exchange.announceNow()
        return kit
    }

    private func prepareAccess(_ state: inout NativeSyncState, at instant: Date) async throws -> Bool {
        guard let access = services.access else { return true }
        let previous = try await exchange.keyRing()
        let canUpload = try await access.prepareSync(spaceID: spaceID, at: instant)
        let ring = try await exchange.keyRing()
        if previous.contains(where: { ring[$0.key] != $0.value }) {
            state.token = nil
            try await exchange.saveWhileEnabled(state)
        }
        return canUpload
    }

    private func settledBeforeSync() async throws -> NativeSyncStatus? {
        if try await services.state.read(spaceID: spaceID) == nil {
            try await removal.settleRemoval()
            if try await services.keys.vault(spaceID: spaceID)?.turningOn == true {
                _ = try await completedTurnOn(account: try await enrollment.ownerAccount())
            }
        }
        guard try await services.state.read(spaceID: spaceID) != nil else { return .off }
        if let pending = try await services.keys.pendingRemoval(spaceID: spaceID) {
            guard pending.confirmed else { return try await status() }
            try await removal.resumeRemoval()
        }
        return nil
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

}
