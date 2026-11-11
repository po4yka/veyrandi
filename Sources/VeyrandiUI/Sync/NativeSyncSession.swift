import Foundation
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
        await run {
            try await engine.join(kit)
            // Sync is on now, even when the first sync below fails.
            publish(try await engine.status())
            publish(try await engine.sync())
            await ledger.load()
        }
        return failure == nil
    }

    public func sync() async {
        guard status.enabled, !busy else { return }
        await run {
            publish(try await engine.sync())
            await ledger.load()
            publish(try await engine.status())
        }
    }

    public func disable() async {
        await run {
            try await engine.disable()
            revealedKit = nil
            publish(.off)
        }
    }

    public func showKit() async {
        await run { revealedKit = try await engine.recoveryKit() }
    }

    public func hideKit() { revealedKit = nil }

    public func dismiss(_ conflict: NativeSyncConflict) async {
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

    /// Both versions of the records of a conflict. Nil when they could not be read.
    public func versions(of conflict: NativeSyncConflict) async -> NativeSyncConflictVersions? {
        try? await engine.versions(of: conflict)
    }

    /// Keeps the version that the fixed order rejected. It syncs to the other devices as a new change.
    public func keepRejected(_ conflict: NativeSyncConflict) async {
        await run {
            try await engine.keepRejected(conflict)
            await ledger.load()
            publish(try await engine.sync())
        }
    }

    private func run(_ work: () async throws -> Void) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await work()
            failure = nil
        } catch is CancellationError {
            // A newer save or the app leaving the foreground cancelled this sync; the next one retries it.
        } catch { failure = error as? NativeSyncError ?? .transport }
    }

    private func publish(_ value: NativeSyncStatus) {
        status = value
        ledger.setWaitingToSync(Set(value.waitingEvents.map { EntityID<LedgerEvent>($0) }))
    }
}
