import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeSyncSession {
    public private(set) var status: NativeSyncStatus = .off
    public var busy: Bool { running || turningOff }
    public var showsEmptyOutbox: Bool {
        status.enabled && !busy && failure == nil && status.waitingCommands == 0 && status.waitingEvents.isEmpty
            && status.conflicts.isEmpty && status.contested == 0 && status.damaged == 0 && status.notices.isEmpty
    }
    public private(set) var failure: NativeSyncError?
    public private(set) var revealedKit: NativeSyncRecoveryKit?
    public var spaceID: SpaceID { engine.spaceID }
    private(set) var syncing = false
    private var running = false
    private(set) var turningOff = false
    @ObservationIgnored private var turnOffs = 0
    public var canTurnOff: Bool { !turningOff && (!running || syncing) }
    private let engine: NativeSyncEngine
    @ObservationIgnored public private(set) lazy var care = NativeSyncCare(engine: engine) { [weak self] in
        await self?.load()
        await self?.sync()
    }
    private let ledger: NativeLedgerSession
    var now: @Sendable () -> Date { ledger.now }
    private let joinOtherBook: @MainActor (NativeSyncRecoveryKit) async -> NativeSyncError?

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

    public func join(text: String) async -> Bool {
        let kit: NativeSyncRecoveryKit
        do {
            kit = try NativeSyncRecoveryKit(text: text)
        } catch {
            failure = .wrongRecoveryKit
            return false
        }
        guard kit.spaceID == engine.spaceID else {
            guard !busy else { return false }
            running = true
            defer { running = false }
            failure = await joinOtherBook(kit)
            return failure == nil
        }
        return await run {
            try await engine.join(kit)
            publish(try await engine.status())
            publish(try await engine.sync())
            await ledger.load()
        } && failure == nil
    }

    public func sync(choice: NativeRelatedChoice? = nil) async {
        guard status.enabled, !busy else { return }
        syncing = true
        defer { syncing = false }
        let before = turnOffs
        await run {
            let synced = try await engine.sync(relatedChoice: choice)
            guard turnOffs == before, !turningOff else { return }
            publish(synced)
            await ledger.load()
            let current = try await engine.status()
            guard turnOffs == before, !turningOff else { return }
            publish(current)
        }
        if turnOffs != before { failure = nil }
    }

    public func disable() async {
        guard canTurnOff else { return }
        turningOff = true
        defer { turningOff = false }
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

    @discardableResult
    public func dismiss(_ review: NativeSyncConflictVersions) async -> Bool {
        if review.status == .applied { return await keepRejected(review) }
        return await run {
            try await engine.dismiss(review)
            publish(try await engine.status())
        }
    }

    public func versions(of conflict: NativeSyncConflict) async -> NativeSyncConflictVersions? {
        do {
            let versions = try await engine.versions(of: conflict)
            failure = nil
            return versions
        } catch is CancellationError {
            return nil
        } catch {
            failure = error as? NativeSyncError ?? .damaged
            return nil
        }
    }

    @discardableResult
    public func keepRejected(_ review: NativeSyncConflictVersions) async -> Bool {
        var kept = false
        await run {
            try await engine.keepRejected(review)
            kept = true
            await ledger.load()
            publish(try await engine.status())
        }
        if kept { await sync() }
        return kept
    }

    @discardableResult
    private func run(_ work: () async throws -> Void) async -> Bool {
        guard !busy else { return false }
        running = true
        defer { running = false }
        let before = turnOffs
        do {
            try await work()
            failure = nil
            return true
        } catch is CancellationError {
            return false
        } catch {
            failure = error as? NativeSyncError ?? .transport
            if let current = await engine.statusIfReadable(), turnOffs == before, !turningOff { publish(current) }
            return false
        }
    }

    private func publish(_ value: NativeSyncStatus) {
        status = value
        ledger.setWaitingToSync(Set(value.waitingEvents.map { EntityID<LedgerEvent>($0) }))
    }
}
