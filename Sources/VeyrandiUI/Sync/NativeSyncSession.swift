public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Main-actor state of iCloud sync for the open book. Saving a record never waits for sync; the row marker shows
/// what iCloud has not acknowledged yet.
@MainActor @Observable
public final class NativeSyncSession {
    public private(set) var status: NativeSyncStatus = .off
    public private(set) var busy = false
    public private(set) var failure: NativeSyncError?
    /// The kit that the person must save. It is set only after Turn on or an explicit request to show it.
    public private(set) var revealedKit: NativeSyncRecoveryKit?
    public var spaceID: SpaceID { engine.spaceID }
    /// The action in progress is a sync, which Turn off can interrupt.
    private var syncing = false
    /// Counts Turn off, so a sync that it interrupted does not report its own end as a failure.
    @ObservationIgnored private var turnOffs = 0
    /// Turn off waits for no sync. Any other action in progress must end first.
    public var canTurnOff: Bool { !busy || syncing }
    private let engine: NativeSyncEngine
    private let ledger: NativeLedgerSession
    private let joinOtherBook: @MainActor (NativeSyncRecoveryKit) async -> NativeSyncError?

    /// `joinOtherBook` opens a new local book with the identity in the kit and joins it; nil means success.
    public init(
        engine: NativeSyncEngine, ledger: NativeLedgerSession,
        joinOtherBook: @escaping @MainActor (NativeSyncRecoveryKit) async -> NativeSyncError?
    ) {
        self.engine = engine
        self.ledger = ledger
        self.joinOtherBook = joinOtherBook
    }

    public func load() async {
        do { publish(try await engine.status()) } catch { failure = error as? NativeSyncError ?? .transport }
    }

    public func enable() async {
        await run {
            revealedKit = try await engine.enable()
            publish(try await engine.status())
            publish(try await engine.sync())
        }
    }

    /// Returns true when this device now syncs the book in the kit.
    public func join(text: String) async -> Bool {
        guard let kit = try? NativeSyncRecoveryKit(text: text) else { failure = .wrongRecoveryKit; return false }
        guard kit.spaceID == engine.spaceID else {
            guard !busy else { return false }
            busy = true
            defer { busy = false }
            failure = await joinOtherBook(kit)
            return failure == nil
        }
        // A join that did not run, because another action is in progress, is not a join.
        return await run {
            try await engine.join(kit)
            // Sync is on now, even when the first sync below fails.
            publish(try await engine.status())
            publish(try await engine.sync())
            await ledger.load()
        } && failure == nil
    }

    public func sync() async {
        guard status.enabled, !busy else { return }
        syncing = true
        defer { syncing = false }
        let before = turnOffs
        await run {
            publish(try await engine.sync())
            await ledger.load()
            publish(try await engine.status())
        }
        // The person turned sync off during this sync. The sync then finds no key, which is not a failure to show.
        if turnOffs != before { failure = nil }
    }

    /// Turn off acts at once, also during a sync: the engine does not queue it, so this does not wait either.
    /// A sync runs after each save and every two minutes, so a confirmed Turn off must not be lost to one.
    public func disable() async {
        guard canTurnOff else { return }
        // Without a sync to interrupt, Turn off is the action in progress, so no sync starts during it.
        let owns = !busy
        if owns { busy = true }
        defer { if owns { busy = false } }
        do {
            try await engine.disable()
            turnOffs += 1
            revealedKit = nil
            publish(.off)
            failure = nil
        } catch { failure = error as? NativeSyncError ?? .transport }
    }

    public func showKit() async {
        await run { revealedKit = try await engine.recoveryKit() }
    }

    public func hideKit() { revealedKit = nil }

    /// Returns true when the conflict is closed.
    @discardableResult
    public func dismiss(_ conflict: NativeSyncConflict) async -> Bool {
        await run {
            try await engine.dismiss(conflict)
            publish(try await engine.status())
        }
    }

    public func removeDevice(_ device: NativeSyncDevice) async {
        await run {
            try await engine.removeDevice(device.id)
            publish(try await engine.status())
        }
    }

    /// Both versions of the records of a conflict. Nil when they could not be read; a conflict whose versions are
    /// the same now has no records.
    public func versions(of conflict: NativeSyncConflict) async -> NativeSyncConflictVersions? {
        try? await engine.versions(of: conflict)
    }

    /// Keeps the version that the fixed order rejected. It syncs to the other devices as a new change. Returns
    /// true when the version is kept; the sync after it can still fail, and the next sync sends the change.
    @discardableResult
    public func keepRejected(_ conflict: NativeSyncConflict) async -> Bool {
        // True from the moment the engine kept the version: a later failure in this action must not leave the
        // choice open, because a second request would apply the version a second time.
        var kept = false
        await run {
            try await engine.keepRejected(conflict)
            kept = true
            await ledger.load()
            publish(try await engine.status())
        }
        if kept { await sync() }
        return kept
    }

    /// Returns true when the work ran and did not fail.
    @discardableResult
    private func run(_ work: () async throws -> Void) async -> Bool {
        guard !busy else { return false }
        busy = true
        defer { busy = false }
        do {
            try await work()
            failure = nil
            return true
        } catch is CancellationError {
            // A newer save or the app leaving the foreground cancelled this sync; the next one retries it.
            return false
        } catch {
            failure = error as? NativeSyncError ?? .transport
            // A failure can change the state: a removed device or a replaced key turns sync off. The screen shows
            // the state that the engine has, and the reason stays until the person acts.
            if let current = try? await engine.status() { publish(current) }
            return false
        }
    }

    private func publish(_ value: NativeSyncStatus) {
        status = value
        ledger.setWaitingToSync(Set(value.waitingEvents.map { EntityID<LedgerEvent>($0) }))
    }
}
