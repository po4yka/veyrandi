import CryptoKit
public import Foundation
public import VeyrandiCore

/// Personal end-to-end encrypted sync of one book. Each accepted command travels as one envelope that only devices
/// with the book key can open; iCloud stores ciphertext and the authenticated header. Every device applies all
/// commands in one fixed order, so every device reaches the same book, and a command that the order rejects becomes
/// a visible conflict instead of a silent loss.
public actor NativeSyncEngine {
    public struct Services: Sendable {
        /// Nil only for an engine that joins a book which is not open yet; it cannot sync.
        let ledger: (any NativeSyncLedger)?
        let transport: any NativeSyncTransport
        let crypto: any NativeSyncCrypto
        let keys: any NativeSyncKeyStore
        let state: any NativeSyncStateStore
        /// Nil for a book that this device never shares in this process, such as a join without an open book.
        let access: (any NativeSyncAccessPreparing)?
        /// How other devices list this device.
        let device: NativeSyncDeviceIdentity

        public init(
            ledger: (any NativeSyncLedger)?, transport: any NativeSyncTransport, crypto: any NativeSyncCrypto,
            keys: any NativeSyncKeyStore, state: any NativeSyncStateStore,
            access: (any NativeSyncAccessPreparing)? = nil, device: NativeSyncDeviceIdentity = .init()
        ) {
            self.device = device
            self.ledger = ledger
            self.transport = transport
            self.crypto = crypto
            self.keys = keys
            self.state = state
            self.access = access
        }
    }

    public nonisolated let spaceID: SpaceID
    private let services: Services
    private static let batchSize = 100
    private static let batchBytes = 1_000_000

    /// Every engine of this book in this process shares it, so state changes of two engines never interleave.
    private let queue: NativeSyncSpaceQueue

    public init(spaceID: SpaceID, services: Services) {
        self.spaceID = spaceID
        self.services = services
        queue = .forSpace(spaceID)
    }

    /// Turns sync on for a book that iCloud does not hold yet, and returns the kit that the person must keep. The
    /// key and kit are saved on this device before iCloud gets the key record, so an interruption never leaves a
    /// key record that nobody can open; a second call resumes it.
    public func enable() async throws -> NativeSyncRecoveryKit { try await queue.run { try await self.enabled() } }

    private func enabled() async throws -> NativeSyncRecoveryKit {
        try await requireAccount()
        try await ledger().requireRebuildable(spaceID: spaceID)
        if let existing = try await services.transport.keyRecord(spaceID: spaceID) {
            guard let kit = try await services.keys.kit(spaceID: spaceID),
                let key = try? services.crypto.open(existing, with: kit),
                try await services.keys.key(spaceID: spaceID) == key
            else { throw NativeSyncError.alreadyEnabled }
            let state = try await services.state.read(spaceID: spaceID) ?? freshState()
            try await services.state.save(state, spaceID: spaceID)
            await announceNow()
            return kit
        }
        let key = try services.crypto.newKey()
        let kit = try services.crypto.newRecoveryKit(spaceID: spaceID)
        try await services.keys.save(key, kit: kit)
        do {
            try await services.transport.createKeyRecord(try services.crypto.seal(key, with: kit), spaceID: spaceID)
        } catch NativeSyncError.alreadyEnabled {
            try? await services.keys.remove(spaceID: spaceID)
            throw NativeSyncError.alreadyEnabled
        }
        // Any other failure keeps the key and kit: iCloud can hold the record although the reply was lost, and the
        // next call resumes with this kit.
        try await services.state.save(freshState(), spaceID: spaceID)
        await announceNow()
        return kit
    }

    /// Lets this device read a book that another device put in iCloud. A wrong kit changes nothing. A book that
    /// joins as a new local book is empty, so it needs no rebuild check.
    public func join(_ kit: NativeSyncRecoveryKit, newBook: Bool = false) async throws {
        try await queue.run { try await self.joined(kit, newBook: newBook) }
    }

    private func joined(_ kit: NativeSyncRecoveryKit, newBook: Bool) async throws {
        guard kit.spaceID == spaceID else { throw NativeSyncError.otherBook }
        try await requireAccount()
        if !newBook { try await ledger().requireRebuildable(spaceID: spaceID) }
        guard let record = try await services.transport.keyRecord(spaceID: spaceID) else {
            throw NativeSyncError.notEnabled
        }
        let key = try services.crypto.open(record, with: kit)
        try await services.keys.save(key, kit: kit)
        try await services.state.save(freshState(), spaceID: spaceID)
        // A device that was removed earlier says that it is back before its first download reads the removal.
        await announceNow()
    }

    /// Stops sync on this device. iCloud keeps its copy; the book on other devices is not changed. It does not wait
    /// in the queue: Turn off acts at once, and a sync that is running finds no key at its next save and stops.
    public func disable() async throws { try await stopped() }

    private func stopped() async throws {
        try await services.keys.remove(spaceID: spaceID)
        try await services.state.remove(spaceID: spaceID)
    }

    /// Nil while sync is off: a kit kept after a failed Turn on is shown only once the book syncs with it.
    public func recoveryKit() async throws -> NativeSyncRecoveryKit? {
        guard try await services.state.read(spaceID: spaceID) != nil else { return nil }
        return try await services.keys.kit(spaceID: spaceID)
    }

    public func status() async throws -> NativeSyncStatus {
        guard let state = try await services.state.read(spaceID: spaceID) else { return .off }
        let local = try await ledger().journalEvents(spaceID: spaceID)
        let waiting = local.filter { !state.uploaded.contains($0.operationID) }
        let own = state.devices.first { $0.id == state.deviceID }?.account
        return .init(
            enabled: true, waitingEvents: waiting.reduce(into: []) { $0.formUnion($1.events) },
            waitingCommands: waiting.count,
            conflicts: state.conflicts.filter { !state.dismissed.contains($0.operationID) }, lastSync: state.lastSync,
            damaged: state.unreadable.count,
            devices: state.devices.filter { !$0.removed && $0.account == own }
                .sorted { ($0.id == state.deviceID ? 0 : 1, $0.name) < ($1.id == state.deviceID ? 0 : 1, $1.name) },
            deviceID: state.deviceID,
            authors: state.devices.reduce(into: [:]) { authors, device in
                if let participant = device.participant { authors[device.id] = participant }
            })
    }

    /// Uploads waiting commands, then fetches and merges the commands of other devices.
    public func sync(at instant: Date = Date()) async throws -> NativeSyncStatus {
        try await queue.run { try await self.synced(at: instant) }
    }

    private func synced(at instant: Date) async throws -> NativeSyncStatus {
        guard var state = try await services.state.read(spaceID: spaceID) else { return .off }
        // A state that another service created, such as a join of a shared book, takes the ledger device ID.
        if let id = services.device.id { state.deviceID = id }
        try await requireAccount()
        let canUpload = try await services.access?.prepareSync(spaceID: spaceID, at: instant) ?? true
        let ring = try await keyRing()
        if canUpload { state = try await upload(state, ring: ring) }
        state = try await download(state, ring: ring)
        if state.devices.contains(where: { $0.id == state.deviceID && $0.removed }) {
            try await stopped()
            throw NativeSyncError.deviceRemoved
        }
        state.lastSync = instant
        if canUpload { state = try await announce(state, ring: ring, at: instant) }
        try await saveWhileEnabled(state)
        return try await status()
    }

    /// Marks another device of this person as removed. It stops sync and keeps its records when it next connects.
    public func removeDevice(_ id: UUID, at instant: Date = Date()) async throws {
        try await queue.run { try await self.removed(id) }
    }

    private func removed(_ id: UUID) async throws {
        guard var state = try await services.state.read(spaceID: spaceID) else { return }
        guard id != state.deviceID, let device = state.devices.first(where: { $0.id == id && !$0.removed }) else {
            throw DomainValidationError.invalidValue("sync device")
        }
        try await requireAccount()
        let removed = NativeSyncDevice(
            id: id, name: device.name, lastSync: device.lastSync, removed: true, account: device.account,
            participant: device.participant)
        let ring = try await keyRing()
        guard let epoch = ring.keys.max(), let key = ring[epoch] else { throw NativeSyncError.missingKey }
        _ = try await services.transport.upload([try sealDevice(removed, key: key, epoch: epoch)], spaceID: spaceID)
        state.devices = state.devices.filter { $0.id != id } + [removed]
        try await saveWhileEnabled(state)
    }

    private func ledger() throws -> any NativeSyncLedger {
        guard let ledger = services.ledger else { throw DomainValidationError.invalidState("sync without a book") }
        return ledger
    }

    /// The keys of every epoch that this device holds. New records use the newest key.
    private func keyRing() async throws -> [Int: NativeSyncKey] {
        guard let key = try await services.keys.key(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        return try await services.keys.epochKeys(spaceID: spaceID).merging([1: key]) { current, _ in current }
    }

    private func requireAccount() async throws {
        guard try await services.transport.accountAvailable() else { throw NativeSyncError.accountUnavailable }
    }

    /// Uploads local commands and held ones that iCloud does not have, in batches of bounded size.
    private func upload(_ current: NativeSyncState, ring: [Int: NativeSyncKey]) async throws -> NativeSyncState {
        var state = current
        guard let epoch = ring.keys.max(), let key = ring[epoch] else { throw NativeSyncError.missingKey }
        let local = try await ledger().syncCommands(spaceID: spaceID).map(\.command)
        let waiting = try (local + state.held).filter { !state.uploaded.contains($0.operationID) }
            .map { try seal($0, key: key, epoch: epoch) }
        var batch: [NativeSyncEnvelope] = []
        for envelope in waiting {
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

    /// Each acknowledged batch is durable, so an interrupted sync does not upload it again.
    private func send(_ batch: [NativeSyncEnvelope], in current: NativeSyncState) async throws -> NativeSyncState {
        var state = current
        state.uploaded.formUnion(try await services.transport.upload(batch, spaceID: spaceID))
        try await saveWhileEnabled(state)
        return state
    }

    /// Sync can stop while a request runs: the person turned it off, or the book was deleted. A late save must not
    /// bring back its state, which can hold plaintext commands.
    private func saveWhileEnabled(_ state: NativeSyncState) async throws {
        // The check follows the save: retirement removes the key first and the state last, so one of the two sees it.
        try await services.state.save(state, spaceID: spaceID)
        guard try await services.keys.key(spaceID: spaceID) != nil else {
            try await services.state.remove(spaceID: spaceID)
            throw NativeSyncError.missingKey
        }
    }

}

extension NativeSyncEngine {
    private func download(_ current: NativeSyncState, ring: [Int: NativeSyncKey]) async throws -> NativeSyncState {
        var state = current
        let fetched = try await services.transport.fetch(spaceID: spaceID, after: state.token)
        var incoming: [NativeSyncCommand] = []
        // A record of an epoch without a key stays listed and the token stays, so a later sync fetches it again.
        var waitsForKey = false
        for envelope in fetched.envelopes {
            if ring[envelope.header.epoch] == nil, envelope.header.epoch > 1 {
                waitsForKey = true
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            if envelope.header.format == NativeSyncHeader.deviceFormat {
                if let device = openDevice(envelope, ring: ring) {
                    state.unreadable.remove(envelope.header.objectID)
                    state.devices = state.devices.filter { $0.id != device.id } + [device]
                } else {
                    state.unreadable.insert(envelope.header.objectID)
                }
                continue
            }
            guard let command = open(envelope, ring: ring) else {
                state.unreadable.insert(envelope.header.objectID)
                continue
            }
            state.unreadable.remove(envelope.header.objectID)
            incoming.append(command)
        }
        let local = try await ledger().syncCommands(spaceID: spaceID).map(\.command)
        let known = Set(local.map(\.operationID))
        let fresh = incoming.filter { !known.contains($0.operationID) }
        let merge = try await ledger().merge(fresh, held: state.held, spaceID: spaceID)
        // Commands from iCloud are already there; they are never uploaded again.
        state.uploaded.formUnion(incoming.map(\.operationID))
        state.received.formUnion(fresh.map(\.operationID))
        state = record(merge.rejected, in: state, candidates: local + fresh + state.held)
        if waitsForKey {
            try? await services.access?.refreshKeys(spaceID: spaceID)
        } else {
            state.token = fetched.token
        }
        return state
    }

    /// Keeps every rejected command for later rebuilds; an accepted one leaves the list.
    private func record(
        _ rejected: [UUID], in current: NativeSyncState, candidates: [NativeSyncCommand]
    ) -> NativeSyncState {
        var state = current
        var commands: [UUID: NativeSyncCommand] = [:]
        for command in candidates { commands[command.operationID] = command }
        state.held = Set(rejected).compactMap { commands[$0] }.sorted(by: NativeSyncCommand.precedes)
        let previous = Dictionary(state.conflicts.map { ($0.operationID, $0) }, uniquingKeysWith: { first, _ in first })
        state.conflicts = state.held.map { command in
            previous[command.operationID]
                ?? .init(
                    operationID: command.operationID,
                    origin: state.received.contains(command.operationID) ? .otherDevice : .thisDevice,
                    committedAt: command.committedAt)
        }
        return state
    }

    private func seal(_ command: NativeSyncCommand, key: NativeSyncKey, epoch: Int) throws -> NativeSyncEnvelope {
        var plaintext = Data()
        withUnsafeBytes(of: command.committedAt.timeIntervalSince1970.bitPattern.bigEndian) {
            plaintext.append(contentsOf: $0)
        }
        plaintext.append(command.payload)
        let header = NativeSyncHeader(spaceID: spaceID, objectID: command.operationID, epoch: epoch)
        return try services.crypto.seal(plaintext, header: header, key: key)
    }

    private func freshState() -> NativeSyncState { .init(deviceID: services.device.id ?? UUID()) }

    /// Best effort: a failure leaves the announcement to the next sync.
    private func announceNow() async {
        guard let state = try? await services.state.read(spaceID: spaceID), let ring = try? await keyRing(),
            let announced = try? await announce(state, ring: ring, at: Date())
        else { return }
        try? await saveWhileEnabled(announced)
    }

    /// Writes the device record of this device with the time of this sync.
    private func announce(
        _ current: NativeSyncState, ring: [Int: NativeSyncKey], at instant: Date
    ) async throws -> NativeSyncState {
        var state = current
        guard let epoch = ring.keys.max(), let key = ring[epoch] else { throw NativeSyncError.missingKey }
        let identity = try await services.transport.accountIdentity() ?? ""
        let account = SHA256.hash(data: Data(identity.utf8)).map { String(format: "%02x", $0) }.joined()
        let device = NativeSyncDevice(
            id: state.deviceID, name: services.device.name, lastSync: instant, account: account,
            participant: await services.device.participant())
        let acknowledged = try await services.transport.upload(
            [try sealDevice(device, key: key, epoch: epoch)], spaceID: spaceID)
        if acknowledged.contains(device.id) { state.devices = state.devices.filter { $0.id != device.id } + [device] }
        return state
    }

    private func sealDevice(_ device: NativeSyncDevice, key: NativeSyncKey, epoch: Int) throws -> NativeSyncEnvelope {
        let header = NativeSyncHeader(
            spaceID: spaceID, objectID: device.id, epoch: epoch, format: NativeSyncHeader.deviceFormat)
        return try services.crypto.seal(try JSONEncoder().encode(device), header: header, key: key)
    }

    private func openDevice(_ envelope: NativeSyncEnvelope, ring: [Int: NativeSyncKey]) -> NativeSyncDevice? {
        guard envelope.header.spaceID == spaceID, let key = ring[envelope.header.epoch],
            let plaintext = try? services.crypto.open(envelope, key: key),
            let device = try? JSONDecoder().decode(NativeSyncDevice.self, from: plaintext),
            device.id == envelope.header.objectID
        else { return nil }
        return device
    }

    /// Nil for a record of another book, an unknown format, or failed authentication. It never becomes a record.
    private func open(_ envelope: NativeSyncEnvelope, ring: [Int: NativeSyncKey]) -> NativeSyncCommand? {
        guard envelope.header.spaceID == spaceID, envelope.header.format == NativeSyncHeader.format,
            let key = ring[envelope.header.epoch], let plaintext = try? services.crypto.open(envelope, key: key),
            plaintext.count > 8
        else { return nil }
        let bits = plaintext.prefix(8).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        let seconds = Double(bitPattern: bits)
        guard seconds.isFinite else { return nil }
        return .init(
            operationID: envelope.header.objectID, committedAt: Date(timeIntervalSince1970: seconds),
            payload: Data(plaintext.dropFirst(8)))
    }
}

/// Conflicts: a rejected command stays held until the person dismisses it or keeps its version.
extension NativeSyncEngine {
    public func dismiss(_ conflict: NativeSyncConflict) async throws {
        try await queue.run { try await self.dismissed(conflict) }
    }

    private func dismissed(_ conflict: NativeSyncConflict) async throws {
        guard var state = try await services.state.read(spaceID: spaceID) else { return }
        state.dismissed.insert(conflict.operationID)
        try await services.state.save(state, spaceID: spaceID)
    }

    public func versions(of conflict: NativeSyncConflict) async throws -> NativeSyncConflictVersions {
        guard let command = try await held(conflict) else { return .init(records: []) }
        return try await ledger().versions(of: command, spaceID: spaceID)
    }

    /// Keeps the version of the rejected command: it becomes a new command that every device applies.
    public func keepRejected(_ conflict: NativeSyncConflict, at instant: Date = Date()) async throws {
        try await queue.run {
            guard let command = try await self.held(conflict) else { return }
            try await self.ledger().reapply(command, spaceID: self.spaceID, at: instant)
            try await self.dismissed(conflict)
        }
    }

    private func held(_ conflict: NativeSyncConflict) async throws -> NativeSyncCommand? {
        try await services.state.read(spaceID: spaceID)?.held.first { $0.operationID == conflict.operationID }
    }
}
